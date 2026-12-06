import Foundation
import Testing
@testable import EulerZiegelCore

@Test("Fortschrittsphasen aggregieren unabhängige Bereiche")
func phaseProgressAggregation() throws {
    let config = try BrickSearchConfiguration(from: 1, to: 10, workers: 2, rangeSize: 5)
    let progress = BrickSearchProgress(configuration: config)
    progress.prepared()
    progress.update(range: 6...10, fraction: 0.5)
    progress.update(range: 1...5, fraction: 0.4)
    var snapshot = progress.snapshot()
    #expect(snapshot.searchFraction == 0.45)
    progress.update(range: 1...5, fraction: 1)
    progress.finished(range: 1...5)
    snapshot = progress.snapshot()
    #expect(snapshot.completedRanges == 1)
    #expect(snapshot.searchFraction == 0.75)
}

@Test("Fortschritt erfasst alle Bereiche und Suchwege")
func phaseProgressCompletes() async throws {
    for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for mode in [BrickSearchMode.direct, .sidePairs] {
            let config = try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm,
                                                      mode: mode, workers: 3, rangeSize: 71)
            let progress = BrickSearchProgress(configuration: config)
            let initial = progress.snapshot()
            #expect(progress.snapshotIfAvailable()?.totalRanges == initial.totalRanges)
            #expect(initial.isPreparing)
            #expect(initial.elapsed == .zero)
            #expect(initial.searchDuration == nil)
            #expect(initial.totalRanges == 4)
            #expect(initial.completedRanges == 0)
            var previous = 0.0
            for try await _ in EulerCore.batches(config, addOns: .init(enabled: true, progress: progress)) {
                let snapshot = progress.snapshot()
                #expect(snapshot.searchFraction >= previous)
                previous = snapshot.searchFraction
            }
            let final = progress.snapshot()
            #expect(!final.isPreparing)
            #expect(final.completedRanges == final.totalRanges)
            #expect(abs(final.searchFraction - 1) < 0.000001)
            let searchDuration = try #require(final.searchDuration)
            #expect(final.preparationDuration + searchDuration == final.elapsed)
            try await Task.sleep(for: .milliseconds(2))
            #expect(progress.snapshot().elapsed == final.elapsed)
        }
    }
}

@Suite("Algorithmus und Ausführungsmodus")
struct AlgorithmSelectionTests {
    @Test(arguments: [(1, 3), (1, 240), (44, 240), (45, 240), (88, 480), (100, 300), (240, 240), (239, 240), (1, 1000)])
    func algorithmsAgree(bounds: (Edge, Edge)) async throws {
        let reference = BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: [])
        let expectedCount = EuclidDirectSearch.generateLegPairs(
            aStart: bounds.0, aEnd: bounds.1
        ).count
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for mode in [BrickSearchMode.direct, .sidePairs] {
                let workers = [1, 3]
                let filters: [BrickSearchFilters] = algorithm == .euclid ? [[]] : [[], .parity, .residues, [.parity, .residues]]
                for workerCount in workers {
                    for filter in filters {
                        let config = try BrickSearchConfiguration(
                            from: bounds.0, to: bounds.1, algorithm: algorithm, mode: mode,
                            filters: filter, workers: workerCount, rangeSize: 71
                        )
                        let result = try await searchAll(config)
                        #expect(result.bricks == reference)
                        #expect(result.tripletCount == (algorithm == .bruteForce && mode == .direct
                            ? nil : expectedCount))
                    }
                }
            }
        }
    }

    @Test("Euklid akzeptiert derzeit keine optionalen Filter")
    func euclidFiltersAreRejected() {
        for mode in [BrickSearchMode.direct, .sidePairs] {
            for filter: BrickSearchFilters in [.parity, .residues, [.parity, .residues]] {
                #expect(throws: BrickSearchError.unsupportedEuclidFilters) {
                    try BrickSearchConfiguration(from: 1, to: 240, algorithm: .euclid, mode: mode, filters: filter)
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
                    return try await searchAll(config)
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
                #expect(try await searchAll(config).bricks.isEmpty)
            }
        }
    }
}

extension AlgorithmSelectionTests {
    @Test func mnUpperBoundary() throws {
        let maximum = EulerCore.maximumEdge
        let scale = maximum / 4
        let config = try BrickSearchConfiguration(
            from: 3 * scale, to: maximum
        )
        let result = try EuclidSidePairSearch.searchSidePairs(configuration: config, largestEdges: (4 * scale)...(4 * scale),
                                  primitives: [LegPair(high: 4, low: 3)])
        #expect(result.sidePairCount == 1)
    }
}

@Test("Direkte Teilbereiche sind disjunkt und erhalten globale Partner und Counts",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCoverage(algorithm: BrickSearchAlgorithm) async throws {
    for bounds in [1...480, 44...240, 45...240, 88...480, 240...240] {
        let expected = BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: [])
        let count = EuclidDirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound).count
        for size in [1, 71, 1000] {
            let config = try BrickSearchConfiguration(from: bounds.lowerBound, to: bounds.upperBound,
                algorithm: algorithm, mode: .direct, workers: 3, rangeSize: size)
            var bricks: [Brick] = []
            var ranges: [Edge] = []
            var counts = 0
            for try await result in EulerCore.batches(config, addOns: .init(enabled: true, tripletCount: true)) {
                #expect(result.bricks.allSatisfy { result.edges.contains($0.a) })
                bricks += result.bricks
                ranges += Array(result.edges)
                counts += result.tripletCount ?? 0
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
