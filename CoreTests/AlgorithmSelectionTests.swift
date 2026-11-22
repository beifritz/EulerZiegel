import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Algorithmus und Ausführungsmodus")
struct AlgorithmSelectionTests {
    @Test(arguments: [(1, 240), (45, 240), (88, 480), (240, 240), (239, 240)])
    func algorithmsAgree(bounds: (Int, Int)) async throws {
        let reference = EulerCore.runScanWithCounts(from: bounds.0, to: bounds.1)
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for mode in [BrickSearchMode.direct, .sidePairs] {
                let workers = mode == .sidePairs ? [1, 3] : [1]
                let filters: [BrickSearchFilters] = algorithm == .bruteForce || mode == .sidePairs
                    ? [[], .parity, .residues, [.parity, .residues]] : [[]]
                for workerCount in workers {
                    for filter in filters {
                        let config = try BrickSearchConfiguration(
                            from: bounds.0, to: bounds.1, algorithm: algorithm, mode: mode,
                            filters: filter, workers: workerCount, rangeSize: 71
                        )
                        let result = try await EulerCore.search(config)
                        #expect(result.bricks == reference.bricks)
                        #expect(result.tripletCount == (algorithm == .bruteForce && mode == .direct
                            ? nil : reference.tripletCount))
                    }
                }
            }
        }
    }

    @Test func invalidCoreCombinations() throws {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            #expect(throws: BrickSearchError.unsupportedParallelism) {
                try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm, mode: .direct, workers: 2)
            }
        }
        #expect(throws: BrickSearchError.invalidFilters) {
            try BrickSearchConfiguration(from: 1, to: 240, mode: .direct, filters: .parity)
        }
        #expect(throws: BrickSearchError.invalidFilters) {
            try BrickSearchConfiguration(from: 1, to: 240, algorithm: .bruteForce, filters: .init(rawValue: 4))
        }
        #expect(throws: BrickSearchError.invalidFilters) {
            try BrickSearchConfiguration(from: 1, to: 240, algorithm: .euclid, mode: .direct, filters: .residues)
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
            try BruteForceBrickScanner.scan(from: 1, to: 1000, filters: .parity) {
                calls += 1
                if calls == 3 { throw CancellationError() }
            }
        }
        #expect(calls == 3)
    }

    @Test func cliAlgorithms() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.profile.algorithm == .euclid)
        #expect(defaults.profile.mode == .sidePairs)
        #expect(defaults.profile.workers == 1)
        #expect(defaults.profile.rangeSize == 100_000)
        for filter in ["none", "parity", "residues", "parity,residues"] {
            let options = try CLIOptions.parse([
                "--algo", "brute-force", "--filters", filter, "--workers", "3", "--range-size", "71"
            ])
            #expect(options.profile.filters.rawValue == filter)
            #expect(options.profile.workers == 3)
            #expect(options.profile.rangeSize == 71)
            #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
        }
        for algorithm in ["euclid", "brute-force"] {
            #expect(try CLIOptions.parse(["--algo", algorithm, "--mode", "direct"]).profile.mode == .direct)
        }
        #expect(try CLIOptions.parse(["--mode", "direct", "--algo", "brute-force", "--filters", "none"])
            .profile.filters == .none)
    }

    @Test(arguments: [
        ["--workers"], ["--mode"], ["--workers", "0"], ["--range-size", "-1"],
        ["--workers", "abc"], ["--range-size", "999999999999999999999999"],
        ["--algo", "euclid", "--mode", "direct", "--workers", "2"],
        ["--algo", "brute-force", "--mode", "direct", "--workers", "2"],
        ["--algo", "unknown"], ["--mode", "unknown"],
        ["--parity", "odd-stride"], ["--mode", "direct", "--filters", "parity"],
        ["--algo", "euclid", "--mode", "direct", "--filters", "none"],
        ["--algo", "brute-force", "--filters", "unknown"],
        ["--strategy", "side-pair"], ["--generator", "mn"],
        ["--workers", "2", "--profile", "x.json"],
        ["--profile", "x.json", "--range-size", "71"]
    ])
    func invalidCLI(arguments: [String]) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
    }

    @Test @MainActor func guiKeepsExplicitAlgorithm() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let profile = RunProfile(name: "SidePair", end: 240, algorithm: .bruteForce,
                                 workers: 3, rangeSize: 71, filters: .parityAndResidues)
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
        model.mode = .direct
        let reference = try model.makeProfile()
        #expect(reference.workers == 1)
        #expect(reference.filters == .parityAndResidues)
        model.algorithm = .euclid
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
        model.mode = .sidePairs
        model.algorithm = .bruteForce
        model.filters = .residues
        model.algorithm = .euclid
        #expect(model.filters == .residues)
        model.mode = .direct
        #expect(model.filters == .none)
    }

    @Test func explicitAlgorithmCancellation() async throws {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for mode in [BrickSearchMode.direct, .sidePairs] {
                let config = try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm, mode: mode)
                let task = Task {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return try await EulerCore.search(config)
                }
                await #expect(throws: CancellationError.self) { try await task.value }
            }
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
                #expect(profile.version == 4)
                #expect(profile.mode == .sidePairs)
                #expect(profile.algorithm.rawValue == strategy)
                #expect(profile.filters == (strategy == "brute-force" && parity == "odd-stride" ? .parity : .none))
                #expect(profile.workers == 3)
                #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)) == profile)
            }
        }
    }

    @Test func versionTwoPreservesAllFourPaths() async throws {
        for (strategy, generator, algorithm, mode) in [
            ("euclid", "mn", BrickSearchAlgorithm.euclid, BrickSearchMode.direct),
            ("brute-force", "mn", .bruteForce, .direct),
            ("side-pair", "mn", .euclid, .sidePairs),
            ("side-pair", "brute-force", .bruteForce, .sidePairs)
        ] {
            let workers = mode == .direct ? 1 : 3
            let filter = generator == "brute-force" ? "parity,residues" : "none"
            let json = """
            {"version":2,"name":"V2","start":45,"end":240,"strategy":"\(strategy)",
            "parity":"odd-stride","generator":"\(generator)","filters":"\(filter)",
            "workers":\(workers),"rangeSize":71}
            """
            let profile = try RunProfileStore.decode(Data(json.utf8))
            #expect(profile.algorithm == algorithm)
            #expect(profile.mode == mode)
            #expect(profile.workers == workers)
            #expect(profile.filters.rawValue == (algorithm == .bruteForce && mode == .direct ? "parity" : filter))
            #expect(try await EulerCore.search(profile.configuration()).bricks.isEmpty)
            let encoded = try RunProfileStore.encode(profile)
            let object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
            #expect(object["strategy"] == nil && object["generator"] == nil)
            #expect(try RunProfileStore.decode(encoded) == profile)
        }
    }
}

extension AlgorithmSelectionTests {
    @Test func versionThreeParityMigration() throws {
        for mode in ["direct", "side-pairs"] {
            for parity in ["none", "odd-stride", "odd-sides"] {
                let json = """
                {"version":3,"name":"V3","start":1,"end":240,"algorithm":"brute-force",
                "mode":"\(mode)","parity":"\(parity)","filters":"none"}
                """
                let profile = try RunProfileStore.decode(Data(json.utf8))
                #expect(profile.version == 4)
                #expect(profile.filters == (mode == "direct" && parity != "none" ? .parity : .none))
                let encoded = try RunProfileStore.encode(profile)
                let object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
                #expect(object["parity"] == nil)
                #expect(try RunProfileStore.decode(encoded) == profile)
            }
        }
    }

    @Test func residueFilterAndUpperBoundary() async throws {
        let off: BrickSearchFilters = []
        let on: BrickSearchFilters = .residues
        #expect(off.allowsSquareCandidate(3))
        #expect(!on.allowsSquareCandidate(3))
        for residue in [0, 1, 4, 9] { #expect(on.allowsSquareCandidate(residue)) }
        for mode in [BrickSearchMode.direct, .sidePairs] {
            for filters: BrickSearchFilters in [[], .parity, .residues, [.parity, .residues]] {
                let config = try BrickSearchConfiguration(
                    from: EulerCore.maximumEdge - 4, to: EulerCore.maximumEdge,
                    algorithm: .bruteForce, mode: mode, filters: filters
                )
                #expect(try await EulerCore.search(config).bricks.isEmpty)
            }
        }
    }
}

extension AlgorithmSelectionTests {
    @Test func mnFiltersInCLIAndProfile() throws {
        for filter in ["none", "parity", "residues", "parity,residues"] {
            let options = try CLIOptions.parse(["--algo", "euclid", "--filters", filter])
            #expect(options.profile.mode == .sidePairs)
            #expect(options.profile.filters.rawValue == filter)
            #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
        }
        let maximum = EulerCore.maximumEdge
        let scale = maximum / 4
        let config = try BrickSearchConfiguration(
            from: 3 * scale, to: maximum, filters: [.parity, .residues]
        )
        let pairs = try sidePairs(configuration: config, largestEdges: (4 * scale)...(4 * scale),
                                  primitives: [Pair(high: 4, low: 3)])
        #expect(pairs[4 * scale] == [3 * scale])
    }
}
