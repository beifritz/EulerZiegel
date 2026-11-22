import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Explizite Algorithmusauswahl")
struct AlgorithmSelectionTests {
    @Test(arguments: [(1, 240), (45, 240), (88, 480), (240, 240), (239, 240)])
    func algorithmsAgree(bounds: (Int, Int)) async throws {
        let reference = EulerCore.runScanWithCounts(from: bounds.0, to: bounds.1)
        let algorithms: [BrickSearchAlgorithm] = [
            .euclid, .bruteForce(parity: .none), .bruteForce(parity: .oddStride),
            .sidePair(generator: .mn),
            .sidePair(generator: .bruteForce),
            .sidePair(generator: .bruteForce, filters: .parity),
            .sidePair(generator: .bruteForce, filters: .residues),
            .sidePair(generator: .bruteForce, filters: [.parity, .residues])
        ]
        for algorithm in algorithms {
            let workers = if case .sidePair = algorithm { [1, 3] } else { [1] }
            for workerCount in workers {
                let parallel = try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: workerCount)
                let result = try await EulerCore.runScanWithCountsAsync(
                    from: bounds.0, to: bounds.1, algorithm: algorithm, parallel: parallel
                )
                #expect(result.bricks == reference.bricks)
                if case .bruteForce = algorithm {
                    #expect(result.tripletCount == nil)
                } else {
                    #expect(result.tripletCount == reference.tripletCount)
                }
            }
        }
    }

    @Test func invalidCoreCombinations() async throws {
        let parallel = try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: 2)
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce(parity: .none)] {
            await #expect(throws: BrickSearchError.unsupportedParallelism) {
                try await EulerCore.runScanAsync(from: 1, to: 240, algorithm: algorithm, parallel: parallel)
            }
        }
        await #expect(throws: BrickSearchError.invalidFilters) {
            try await EulerCore.runScanAsync(from: 1, to: 240, algorithm: .sidePair(generator: .mn, filters: .parity))
        }
    }

    @Test func referenceCancellationHooks() throws {
        var calls = 0
        #expect(throws: CancellationError.self) {
            try EuclidBrickScanner.buildBricks(aStart: 1, aEnd: 1000) {
                calls += 1
                if calls == 3 { throw CancellationError() }
            }
        }
        #expect(calls == 3)
        calls = 0
        #expect(throws: CancellationError.self) {
            try BruteForceBrickScanner.scan(from: 1, to: 1000, parityStrategy: .oddStride) {
                calls += 1
                if calls == 3 { throw CancellationError() }
            }
        }
        #expect(calls == 3)
    }

    @Test func cliAlgorithms() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.profile.strategy == .sidePair)
        #expect(defaults.profile.generator == .mn)
        #expect(defaults.profile.workers == 1)
        #expect(defaults.profile.rangeSize == 100_000)
        for filter in ["none", "parity", "residues", "parity,residues"] {
            let options = try CLIOptions.parse([
                "--strategy", "side-pair", "--generator", "brute-force",
                "--filters", filter, "--workers", "3", "--range-size", "71"
            ])
            #expect(options.profile.filters.rawValue == filter)
            #expect(options.profile.workers == 3)
            #expect(options.profile.rangeSize == 71)
            #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
        }
        #expect(try CLIOptions.parse(["--strategy", "euclid"]).profile.strategy == .euclid)
    }

    @Test(arguments: [
        ["--workers"], ["--range-size"], ["--workers", "0"], ["--range-size", "-1"],
        ["--workers", "abc"], ["--range-size", "999999999999999999999999"],
        ["--strategy", "euclid", "--workers", "2"],
        ["--strategy", "brute-force", "--workers", "2"],
        ["--strategy", "euclid", "--generator", "mn"],
        ["--strategy", "side-pair", "--parity", "odd-stride"],
        ["--strategy", "side-pair", "--filters", "parity"],
        ["--generator", "unknown"], ["--filters", "unknown"],
        ["--workers", "2", "--profile", "x.json"],
        ["--profile", "x.json", "--range-size", "71"]
    ])
    func invalidCLI(arguments: [String]) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
    }

    @Test @MainActor func guiKeepsExplicitAlgorithm() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let profile = RunProfile(name: "SidePair", end: 240, workers: 3, rangeSize: 71,
                                 generator: .bruteForce, filters: .parityAndResidues)
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
        model.strategy = .euclid
        let reference = try model.makeProfile()
        #expect(reference.workers == 1)
        #expect(reference.filters == .none)
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
    }

    @Test func explicitAlgorithmCancellation() async {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce(parity: .oddStride), .sidePair(generator: .mn)] {
            let task = Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return try await EulerCore.runScanAsync(from: 1, to: 240, algorithm: algorithm)
            }
            await #expect(throws: CancellationError.self) { try await task.value }
        }
    }

    @Test func migrationKeepsGenerators() throws {
        for strategy in ["euclid", "brute-force"] {
            for parity in ["none", "odd-stride"] {
                let json = """
                {"version":1,"name":"Alt","start":1,"end":240,"strategy":"\(strategy)",
                "parity":"\(parity)","workers":3,"rangeSize":71}
                """
                let profile = try RunProfileStore.decode(Data(json.utf8))
                #expect(profile.version == 2)
                #expect(profile.strategy == .sidePair)
                #expect(profile.generator == (strategy == "euclid" ? .mn : .bruteForce))
                #expect(profile.filters == (strategy == "brute-force" && parity == "odd-stride" ? .parity : .none))
                #expect(profile.workers == 3)
                #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)) == profile)
            }
        }
    }
}
