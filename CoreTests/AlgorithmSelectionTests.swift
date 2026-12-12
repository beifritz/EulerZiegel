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
    for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
        for mode in [BrickSearchMode.direct, .sidePairs] where algorithm != .gaussian || mode == .sidePairs {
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
    @Test("Alle Suchwege liefern für begrenzte und schmale Bereiche dieselben Ergebnisse",
          arguments: [1...1, 3...4, 100...1000, 34_567...45_987, 100_000...100_000, 100_000...100_002])
    func boundedAndNarrowRanges(bounds: ClosedRange<Edge>) async throws {
        let expected = try BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: []).sorted()
        if bounds == 100...1000 {
            let known = [(275, 252, 240), (550, 504, 480), (693, 480, 140),
                         (720, 351, 132), (792, 231, 160), (825, 756, 720), (960, 468, 176)]
            #expect(expected == known.compactMap { Brick(a: $0.0, b: $0.1, c: $0.2) }.sorted())
        }
        var referenceCount: Int?
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearchMode.direct, .sidePairs] where algorithm != .gaussian || mode == .sidePairs {
                let config = try BrickSearchConfiguration(from: bounds.lowerBound, to: bounds.upperBound,
                    algorithm: algorithm, mode: mode, workers: 3, rangeSize: max(1, (bounds.count + 2) / 3))
                var bricks: [Brick] = []
                var ranges: [ClosedRange<Edge>] = []
                var counts: [Int?] = []
                for try await batch in EulerCore.batches(config, addOns: .init(enabled: true, tripletCount: true)) {
                    bricks += batch.bricks
                    ranges.append(batch.edges)
                    counts.append(batch.tripletCount)
                }
                #expect(bricks.sorted() == expected)
                #expect(Set(bricks).count == bricks.count)
                #expect(ranges.flatMap { Array($0) }.sorted() == Array(bounds))
                if algorithm == .bruteForce && mode == .direct {
                    #expect(counts.allSatisfy { $0 == nil })
                } else {
                    #expect(counts.allSatisfy { $0 != nil })
                    let total = counts.compactMap { $0 }.reduce(0, +)
                    if let referenceCount { #expect(total == referenceCount) }
                    else { referenceCount = total }
                }
            }
        }
    }

    @Test(arguments: [(1, 3), (1, 240), (44, 240), (45, 240), (88, 480), (100, 300), (240, 240), (239, 240), (1, 1000)])
    func algorithmsAgree(bounds: (Edge, Edge)) async throws {
        let reference = try BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: [])
        let expectedCount = try EuclidDirectSearch.generateLegPairs(
            aStart: bounds.0, aEnd: bounds.1
        ).count
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearchMode.direct, .sidePairs] where algorithm != .gaussian || mode == .sidePairs {
                let workers = [1, 3]
                let filters: [BrickSearchFilters] = algorithm == .bruteForce ? [[], .parity, .residues, [.parity, .residues]] : [[]]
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

    @Test("Gauß akzeptiert nur Seitenpaare ohne Filter")
    func gaussianConfigurationIsRestricted() throws {
        for filter: BrickSearchFilters in [[], .parity, .residues, [.parity, .residues]] {
            #expect(throws: BrickSearchError.unsupportedGaussianConfiguration) {
                try BrickSearchConfiguration(from: 1, to: 240, algorithm: .gaussian, mode: .direct, filters: filter)
            }
            if !filter.isEmpty {
                #expect(throws: BrickSearchError.unsupportedGaussianConfiguration) {
                    try BrickSearchConfiguration(from: 1, to: 240, algorithm: .gaussian, mode: .sidePairs, filters: filter)
                }
            }
        }
        #expect(try BrickSearchConfiguration(from: 1, to: 240, algorithm: .gaussian).mode == .sidePairs)
    }

    @Test func unknownFilterBitsAreRejected() {
        #expect(throws: BrickSearchError.invalidFilters) {
            try BrickSearchConfiguration(from: 1, to: 240, algorithm: .bruteForce, filters: .init(rawValue: 4))
        }
    }

    @Test(arguments: [1, 3]) func explicitAlgorithmCancellation(workers: Int) async throws {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearchMode.direct, .sidePairs] where algorithm != .gaussian || mode == .sidePairs {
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
                                  primitives: [LegPair(high: 4, low: 3)], hooks: RuntimeHooks())
        #expect(result.sidePairCount == 1)
    }
}

@Test("Direkte Teilbereiche sind disjunkt und erhalten globale Partner und Counts",
      arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
func directRangeCoverage(algorithm: BrickSearchAlgorithm) async throws {
    for bounds in [1...480, 44...240, 45...240, 88...480, 240...240] {
        let expected = try BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: [])
        let count = try EuclidDirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound).count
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
    let prepared = try EuclidDirectSearch.prepare(aStart: 1, aEnd: 1000)
    let task = Task {
        withUnsafeCurrentTask { $0?.cancel() }
        switch algorithm {
        case .euclid:
            _ = try EuclidDirectSearch.scan(prepared, largestEdges: 1...1000, hooks: RuntimeHooks())
        case .bruteForce:
            _ = try BruteForceDirectSearch.scan(from: 1, to: 1000, filters: [], largestEdges: 1...1000, hooks: RuntimeHooks())
        case .gaussian:
            // Gauß hat keinen Direktmodus; Abbruch prüft explicitAlgorithmCancellation.
            preconditionFailure("Gauß ist kein Argument dieses Tests")
        }
    }
    await #expect(throws: CancellationError.self) { try await task.value }
}

@Suite("Fähigkeiten je Suchweg")
struct CapabilityTests {
    @Test("Tabelle aller Suchwege")
    func table() throws {
        let general: Set<BrickSearchAddOn> = [.cancellation, .progress, .signposts]
        let expected: [(BrickSearchAlgorithm, BrickSearchMode, BrickSearchFilters, Set<BrickSearchAddOn>)?] = [
            (.euclid, .direct, [], general.union([.tripletCount])),
            (.euclid, .sidePairs, [], general.union([.tripletCount, .sidePairCapacity])),
            (.bruteForce, .direct, [.parity, .residues], general.union([.filterStatistics])),
            (.bruteForce, .sidePairs, [.parity, .residues], general.union([.tripletCount, .sidePairCapacity, .filterStatistics])),
            (.gaussian, .sidePairs, [], general.union([.tripletCount, .sidePairCapacity]))
        ]
        for case let (algorithm, mode, filters, addOns)? in expected {
            let capabilities = try #require(BrickSearchCapabilities.of(algorithm: algorithm, mode: mode))
            #expect(capabilities.filters == filters)
            #expect(capabilities.addOns == addOns)
            #expect(try BrickSearchConfiguration(from: 1, to: 100, algorithm: algorithm, mode: mode, filters: filters).capabilities == capabilities)
        }
        #expect(BrickSearchCapabilities.of(algorithm: .gaussian, mode: .direct) == nil)
        #expect(BrickSearchAddOn.allCases.filter(\.isGeneral) == [.cancellation, .progress, .signposts])
    }

    @Test("Wirkungslose Add-ons je Suchweg")
    func ineffectiveAddOns() throws {
        let all = BrickSearchAddOns(enabled: true, cancellation: true, tripletCount: true, sidePairCapacity: 4, filterStatistics: true, signposts: true)
        let bruteForceDirect = try BrickSearchConfiguration(from: 1, to: 100, algorithm: .bruteForce, mode: .direct)
        #expect(all.ineffective(for: bruteForceDirect) == [.tripletCount, .sidePairCapacity])
        let euclidDirect = try BrickSearchConfiguration(from: 1, to: 100, algorithm: .euclid, mode: .direct)
        #expect(all.ineffective(for: euclidDirect) == [.sidePairCapacity, .filterStatistics])
        let gauss = try BrickSearchConfiguration(from: 1, to: 100, algorithm: .gaussian)
        #expect(all.ineffective(for: gauss) == [.filterStatistics])
        let bruteForceSidePairs = try BrickSearchConfiguration(from: 1, to: 100, algorithm: .bruteForce)
        #expect(all.ineffective(for: bruteForceSidePairs).isEmpty)
        let off = BrickSearchAddOns(enabled: false, tripletCount: true, filterStatistics: true)
        #expect(off.ineffective(for: euclidDirect).isEmpty)
    }
}
