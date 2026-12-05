import Foundation
import Testing
@testable import EulerZiegelCore

@Test("Fortschrittsphasen aggregieren unabhängige Bereiche")
func phaseProgressAggregation() throws {
    let config = try BrickSearchConfiguration(from: 1, to: 10, workers: 2, rangeSize: 5)
    let progress = BrickSearchProgress(configuration: config)
    progress.prepared()
    progress.update(range: 6...10, pairs: true, fraction: 0.5)
    progress.update(range: 1...5, pairs: true, fraction: 1)
    progress.update(range: 1...5, pairs: false, fraction: 0.4)
    var snapshot = progress.snapshot()
    #expect(snapshot.pairsFraction == 0.75)
    #expect(snapshot.scanFraction == 0.2)
    progress.update(range: 1...5, pairs: false, fraction: 1)
    progress.finished(range: 1...5)
    snapshot = progress.snapshot()
    #expect(snapshot.completedRanges == 1)
    #expect(snapshot.scanFraction == 0.5)
    #expect(snapshot.pairsFraction == 0.75)
}

@Test("Fortschritt erfasst alle Bereiche und Suchwege")
func phaseProgressCompletes() async throws {
    for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for mode in [BrickSearchMode.direct, .sidePairs] {
            let config = try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm,
                                                      mode: mode, workers: 3, rangeSize: 71)
            let progress = BrickSearchProgress(configuration: config)
            let initial = progress.snapshot()
            #expect(initial.isPreparing)
            #expect(initial.totalRanges == 4)
            #expect(initial.completedRanges == 0)
            var previous = 0.0
            for try await _ in EulerCore.batches(config, progress: progress) {
                let snapshot = progress.snapshot()
                #expect(snapshot.scanFraction >= previous)
                previous = snapshot.scanFraction
            }
            let final = progress.snapshot()
            #expect(!final.isPreparing)
            #expect(final.completedRanges == final.totalRanges)
            #expect(abs(final.scanFraction - 1) < 0.000001)
            if mode == .sidePairs {
                #expect(abs(final.pairsFraction - 1) < 0.000001)
            }
        }
    }
}

@Suite("Algorithmus und Ausführungsmodus")
struct AlgorithmSelectionTests {
    @Test(arguments: [(1, 3), (1, 240), (44, 240), (45, 240), (88, 480), (100, 300), (240, 240), (239, 240), (1, 1000)])
    func algorithmsAgree(bounds: (Edge, Edge)) async throws {
        let reference = BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: [])
        let expectedCount = EuclidDirectSearch.generateLegPairs(
            aStart: bounds.0, aEnd: bounds.1, bothLegsInRange: true
        ).count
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
                        #expect(result.bricks == reference)
                        #expect(result.tripletCount == (algorithm == .bruteForce && mode == .direct
                            ? nil : expectedCount))
                    }
                }
            }
        }
    }

    @Test func unknownFilterBitsAreRejected() {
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

    @Test(arguments: [1, 3]) func explicitAlgorithmCancellation(workers: Int) async throws {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for mode in [BrickSearchMode.direct, .sidePairs] {
                let config = try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm, mode: mode, workers: workers)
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
        #expect(EulerCore.maximumEdge == 3_037_000_499)
        let off: BrickSearchFilters = []
        let on: BrickSearchFilters = .residues
        #expect(off.allowsSquareCandidate(3))
        #expect(!on.allowsSquareCandidate(3))
        for residue: SquareSum in [0, 1, 4, 9] { #expect(on.allowsSquareCandidate(residue)) }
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
    @Test func mnFiltersAtUpperBoundary() throws {
        let maximum = EulerCore.maximumEdge
        let scale = maximum / 4
        let config = try BrickSearchConfiguration(
            from: 3 * scale, to: maximum, filters: [.parity, .residues]
        )
        let pairs = try sidePairs(configuration: config, largestEdges: (4 * scale)...(4 * scale),
                                  primitives: [LegPair(high: 4, low: 3)])
        #expect(pairs[4 * scale] == [3 * scale])
    }
}

@Test("Direkte Teilbereiche sind disjunkt und erhalten globale Partner und Counts",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCoverage(algorithm: BrickSearchAlgorithm) async throws {
    for bounds in [1...480, 44...240, 45...240, 88...480, 240...240] {
        let expected = BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: [])
        let count = EuclidDirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound,
                                                       bothLegsInRange: true).count
        for size in [1, 71, 1000] {
            let config = try BrickSearchConfiguration(from: bounds.lowerBound, to: bounds.upperBound,
                algorithm: algorithm, mode: .direct, workers: 3, rangeSize: size)
            var bricks: [Brick] = []
            var ranges: [Edge] = []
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

@Test("Direkte Bereichsfunktion prüft Task-Abbruch während der Berechnung",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCancellation(algorithm: BrickSearchAlgorithm) async throws {
    let task = Task {
        var checks = 0
        func checkCancellation() throws {
            checks += 1
            if checks == 3 { withUnsafeCurrentTask { $0?.cancel() } }
            try Task.checkCancellation()
        }
        switch algorithm {
        case .euclid:
            let prepared = EuclidDirectSearch.prepare(aStart: 1, aEnd: 1000, checkCancellation: {})
            _ = try EuclidDirectSearch.scan(prepared, largestEdges: 1...1000,
                                           checkCancellation: checkCancellation)
        case .bruteForce:
            _ = try BruteForceDirectSearch.scan(from: 1, to: 1000, filters: [], largestEdges: 1...1000,
                                                checkCancellation: checkCancellation)
        }
    }
    await #expect(throws: CancellationError.self) { try await task.value }
}
