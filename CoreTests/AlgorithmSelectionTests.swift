import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Algorithmus und Ausführungsmodus")
struct AlgorithmSelectionTests {
    @Test(arguments: [(1, 240), (45, 240), (88, 480), (240, 240), (239, 240)])
    func algorithmsAgree(bounds: (Int, Int)) async throws {
        let reference = EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1)
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for mode in [BrickSearchMode.direct, .sidePairs] {
                let workers = [1, 3]
                let filters: [BrickSearchFilters] = [[], .parity, .residues, [.parity, .residues]]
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
        #expect(throws: BrickSearchError.invalidFilters) {
            try BrickSearchConfiguration(from: 1, to: 240, algorithm: .bruteForce, filters: .init(rawValue: 4))
        }
    }

    @Test func referenceCancellationHooks() throws {
        var calls = 0
        #expect(throws: CancellationError.self) {
            try EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 1000) {
                calls += 1
                if calls == 3 { throw CancellationError() }
            }
        }
        #expect(calls == 3)
        calls = 0
        #expect(throws: CancellationError.self) {
            try BruteForceDirectSearch.scan(from: 1, to: 1000, filters: .parity) {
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
            let direct = try CLIOptions.parse(["--algo", algorithm, "--mode", "direct", "--workers", "3", "--range-size", "71"])
            #expect(direct.profile.workers == 3)
            #expect(direct.profile.rangeSize == 71)
            #expect(try RunProfileStore.decode(RunProfileStore.encode(direct.profile)) == direct.profile)
        }
        #expect(try CLIOptions.parse(["--mode", "direct", "--algo", "brute-force", "--filters", "none"])
            .profile.filters == .none)
    }

    @Test(arguments: [
        ["--workers"], ["--mode"], ["--workers", "0"], ["--range-size", "-1"],
        ["--workers", "abc"], ["--range-size", "999999999999999999999999"],
        ["--algo", "unknown"], ["--mode", "unknown"],
        ["--parity", "odd-stride"],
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
        #expect(reference.workers == 3)
        #expect(reference.rangeSize == 71)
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
        #expect(model.filters == .residues)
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

}

extension AlgorithmSelectionTests {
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

@Test("Direkte Teilbereiche sind disjunkt und erhalten globale Partner und Counts",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCoverage(algorithm: BrickSearchAlgorithm) async throws {
    for bounds in [1...480, 44...240, 45...240, 88...480, 240...240] {
        let expected = BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: [])
        let count = EuclidDirectSearch.generateTriplets(aStart: bounds.lowerBound, aEnd: bounds.upperBound,
                                                       bothLegsInRange: true).count
        for size in [1, 71, 1000] {
            let config = try BrickSearchConfiguration(from: bounds.lowerBound, to: bounds.upperBound,
                algorithm: algorithm, mode: .direct, workers: 3, rangeSize: size)
            var bricks: [Brick] = []
            var ranges: [Int] = []
            var counts = 0
            for try await result in SearchDispatcher.ranges(config, parallel: config.parallel) {
                #expect(result.bricks.allSatisfy { result.largestEdgeRange.contains($0.a) })
                bricks += result.bricks
                ranges += Array(result.largestEdgeRange)
                counts += result.sidePairCount
            }
            #expect(ranges.sorted() == Array(bounds))
            #expect(bricks.sorted() == expected)
            #expect(Set(bricks).count == bricks.count)
            #expect(counts == (algorithm == .euclid ? count : 0))
        }
    }
}

@Test("Direkte Bereichssuche bricht während der Arbeit kooperativ ab",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCancellation(algorithm: BrickSearchAlgorithm) async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 100_000, algorithm: algorithm,
                                              mode: .direct, workers: 3, rangeSize: 10_000)
    let task = Task { try await EulerCore.search(config) }
    try await Task.sleep(for: .milliseconds(10))
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
}

@Test("Euklid direkt akzeptiert alle Filter in CLI und Profil", arguments: ["none", "parity", "residues", "parity,residues"])
func directEuclidFilterProfile(filter: String) throws {
    let options = try CLIOptions.parse(["--algo", "euclid", "--mode", "direct", "--filters", filter,
                                       "--workers", "3", "--range-size", "71"])
    #expect(options.profile.filters.rawValue == filter)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
}
