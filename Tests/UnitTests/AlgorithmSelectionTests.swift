import Foundation
import Testing
@testable import EulerZiegelCore

@Test("Fortschrittsphasen aggregieren unabhängige Bereiche")
func phaseProgressAggregation() throws {
    let config = try BrickSearch.Configuration(from: 1, to: 10, workers: 2, rangeSize: 5)
    let progress = BrickSearch.Progress(configuration: config)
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
    for algorithm in [BrickSearch.Algorithm.euclid, .bruteForce, .gaussian] {
        for mode in [BrickSearch.Mode.direct, .sidePairs] {
            let config = try BrickSearch.Configuration(from: 1, to: 240, algorithm: algorithm,
                                                      mode: mode, workers: 3, rangeSize: 71)
            let progress = BrickSearch.Progress(configuration: config)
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
        let expected = try BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: []).filter(\.isPrimitive).sorted()
        if bounds == 100...1000 {
            let known = [(275, 252, 240), (693, 480, 140), (792, 231, 160)]
            #expect(expected == known.compactMap { Brick(a: $0.0, b: $0.1, c: $0.2) }.sorted())
        }
        var referenceCount: Int?
        for algorithm in [BrickSearch.Algorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearch.Mode.direct, .sidePairs] {
                let config = try BrickSearch.Configuration(from: bounds.lowerBound, to: bounds.upperBound,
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
                if !config.path.addOns.contains(.tripletCount) {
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
        let reference = try BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: []).filter(\.isPrimitive)
        let expectedCount = try EuclidDirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1).filter(\.fitsPrimitiveBrick).count
        for algorithm in [BrickSearch.Algorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearch.Mode.direct, .sidePairs] {
                let workers = [1, 3]
                let filters: [FilterSet] = algorithm == .bruteForce ? FilterSet.combinations : [[]]
                for workerCount in workers {
                    for filter in filters {
                        let config = try BrickSearch.Configuration(
                            from: bounds.0, to: bounds.1, algorithm: algorithm, mode: mode,
                            options: algorithm == .bruteForce ? filter.options : [:], workers: workerCount, rangeSize: 71
                        )
                        let result = try await searchAll(config)
                        #expect(result.bricks == reference)
                        #expect(result.tripletCount == (config.path.addOns.contains(.tripletCount) ? expectedCount : nil))
                    }
                }
            }
        }
    }

    @Test("Optionen anderer Suchwege werden abgelehnt")
    func foreignOptionsAreRejected() {
        for mode in [BrickSearch.Mode.direct, .sidePairs] {
            #expect(throws: BrickSearch.Error.unknownOption(key: "parity", path: "euclid/\(mode.rawValue)")) {
                try BrickSearch.Configuration(from: 1, to: 240, algorithm: .euclid, mode: mode, options: ["parity": "on"])
            }
            #expect(throws: BrickSearch.Error.unknownOption(key: "residues", path: "gaussian/\(mode.rawValue)")) {
                try BrickSearch.Configuration(from: 1, to: 240, algorithm: .gaussian, mode: mode, options: ["residues": "on"])
            }
            #expect(throws: BrickSearch.Error.unknownOption(key: "masks", path: "brute-force/\(mode.rawValue)")) {
                try BrickSearch.Configuration(from: 1, to: 240, algorithm: .bruteForce, mode: mode, options: ["masks": "all"])
            }
        }
    }

    @Test("Ungültige Werte werden abgelehnt, fehlende Achsen erhalten ihren Standard")
    func optionValues() throws {
        #expect(throws: BrickSearch.Error.invalidOptionValue(key: "parity", value: "maybe", allowed: ["off", "on"])) {
            try BrickSearch.Configuration(from: 1, to: 240, algorithm: .bruteForce, options: ["parity": "maybe"])
        }
        let gauss = try BrickSearch.Configuration(from: 1, to: 240, algorithm: .gaussian, options: ["masks": "all"])
        #expect(gauss.options == ["masks": "all", "factors": "sieve"])
        #expect(try BrickSearch.Configuration(from: 1, to: 240).options == ["masks": "half", "factors": "sieve"])
    }

    @Test("Genau ein bevorzugter Weg je Verfahren; Standard gaussian/direct")
    func preferredPaths() throws {
        for algorithm in BrickSearch.Algorithm.allCases {
            #expect(BrickSearch.Path.all.filter { $0.algorithm == algorithm && $0.isPreferred }.count == 1)
        }
        #expect(BrickSearch.Algorithm.allCases.map(\.preferredMode) == [.sidePairs, .sidePairs, .direct])
        let standard = try BrickSearch.Configuration(from: 1, to: 240)
        #expect((standard.algorithm, standard.mode) == (.gaussian, .direct))
        #expect(try BrickSearch.Configuration(from: 1, to: 240, algorithm: .bruteForce).mode == .sidePairs)
    }

    @Test(arguments: [1, 3]) func explicitAlgorithmCancellation(workers: Int) async throws {
        for algorithm in [BrickSearch.Algorithm.euclid, .bruteForce, .gaussian] {
            for mode in [BrickSearch.Mode.direct, .sidePairs] {
                let config = try BrickSearch.Configuration(from: 1, to: 240, algorithm: algorithm, mode: mode, workers: workers)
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
    @Test("Brute Force mit allen Filtern an der oberen Kantengrenze")
    func filtersAtUpperBoundary() async throws {
        #expect(EulerCore.maximumEdge == 3_037_000_499)
        #expect(AnyResidue.allows(3))
        for mode in [BrickSearch.Mode.direct, .sidePairs] {
            for filters in FilterSet.combinations {
                let config = try BrickSearch.Configuration(
                    from: EulerCore.maximumEdge - 4, to: EulerCore.maximumEdge,
                    algorithm: .bruteForce, mode: mode, options: filters.options
                )
                #expect(try await searchAll(config).bricks.isEmpty)
            }
        }
    }
}

@Test("Direkte Teilbereiche sind disjunkt und erhalten globale Partner und Counts",
      arguments: BrickSearch.Algorithm.allCases)
func directRangeCoverage(algorithm: BrickSearch.Algorithm) async throws {
    for bounds in [1...480, 44...240, 45...240, 88...480, 240...240] {
        let expected = try BruteForceDirectSearch.scan(from: bounds.lowerBound, to: bounds.upperBound, filters: []).filter(\.isPrimitive)
        let count = try EuclidDirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound).filter(\.fitsPrimitiveBrick).count
        for size in [1, 71, 1000] {
            let config = try BrickSearch.Configuration(from: bounds.lowerBound, to: bounds.upperBound,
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
            #expect(counts == (config.path.addOns.contains(.tripletCount) ? count : 0))
        }
    }
}

@Test("Direkte Bereichsfunktion prüft Task-Abbruch während der Berechnung",
      arguments: BrickSearch.Algorithm.allCases)
func directRangeCancellation(algorithm: BrickSearch.Algorithm) async throws {
    let configuration = try BrickSearch.Configuration(from: 1, to: 1000, algorithm: algorithm, mode: .direct)
    let path = try #require(SearchPaths.type(algorithm: algorithm, mode: .direct))
    try await checkRangeCancellation(path, configuration)
}

/// Bereitet außerhalb des abgebrochenen Tasks vor; nur die Bereichssuche läuft abgebrochen.
private func checkRangeCancellation<P: SearchPath>(_ path: P.Type, _ configuration: BrickSearch.Configuration) async throws {
    let prepared = try P.prepareRun(configuration)
    let task = Task {
        withUnsafeCurrentTask { $0?.cancel() }
        _ = try P.scanRange(configuration.edges, configuration: configuration, prepared: prepared, hooks: RuntimeHooks())
    }
    await #expect(throws: CancellationError.self) { try await task.value }
}

@Suite("Fähigkeiten je Suchweg")
struct CapabilityTests {
    @Test("Tabelle aller Suchwege aus den Fähigkeitsprotokollen")
    func table() throws {
        let general: Set<BrickSearch.AddOn> = [.cancellation, .progress, .signposts]
        let expected: [(BrickSearch.Algorithm, BrickSearch.Mode, [String], Set<BrickSearch.AddOn>)] = [
            (.euclid, .direct, ["generator"], general.union([.tripletCount])),
            (.euclid, .sidePairs, ["generator"], general.union([.tripletCount, .sidePairCapacity, .filterStatistics])),
            (.bruteForce, .direct, ["lowerBound", "parity", "residues"], general.union([.filterStatistics])),
            (.bruteForce, .sidePairs, ["lowerBound", "parity", "residues"], general.union([.tripletCount, .sidePairCapacity, .filterStatistics])),
            (.gaussian, .direct, ["masks", "factors"], general.union([.tripletCount, .filterStatistics])),
            (.gaussian, .sidePairs, ["masks", "factors"], general.union([.tripletCount, .sidePairCapacity, .filterStatistics]))
        ]
        #expect(BrickSearch.Path.all.map(\.id) == expected.map { "\($0.0.rawValue)/\($0.1.rawValue)" })
        for (algorithm, mode, keys, addOns) in expected {
            let path = try #require(BrickSearch.Path.find(algorithm: algorithm, mode: mode))
            #expect(path.options.map(\.key) == keys)
            #expect(path.addOns == addOns)
            #expect(try BrickSearch.Configuration(from: 1, to: 100, algorithm: algorithm, mode: mode).path == path)
        }
        #expect(BrickSearch.AddOn.allCases.filter(\.isGeneral) == [.cancellation, .progress, .signposts])
    }

    @Test("Phasennamen je Suchweg für CLI und GUI")
    func phaseNames() {
        let expected = [
            "euclid/direct": ("Tripelgraph erzeugen", "Suche"),
            "euclid/side-pairs": ("Primitive Seitenpaare erzeugen", "Skalieren und Suchen"),
            "brute-force/direct": ("Suche vorbereiten", "Suche"),
            "brute-force/side-pairs": ("Suche vorbereiten", "Seitenpaare und Suche"),
            "gaussian/direct": ("Suche vorbereiten", "Suche"),
            "gaussian/side-pairs": ("Suche vorbereiten", "Zerlegen und Suchen")
        ]
        #expect(Set(BrickSearch.Path.all.map(\.id)) == Set(expected.keys))
        for path in BrickSearch.Path.all {
            #expect(path.preparationPhase == expected[path.id]?.0)
            #expect(path.searchPhase == expected[path.id]?.1)
        }
    }

    @Test("Suchvertrag enthält Suchweg, vollständige Optionen, Grenzen und Version und ist Codable")
    func contract() async throws {
        let configuration = try BrickSearch.Configuration(from: 44, to: 500, algorithm: .gaussian, mode: .direct, options: ["factors": "trial"], workers: 2, rangeSize: 100)
        let contract = configuration.contract
        #expect(contract.path == "gaussian/direct")
        #expect(contract.options == ["masks": "half", "factors": "trial"])
        #expect(contract.edges == 44...500)
        #expect(!contract.coreVersion.isEmpty)
        let decoded = try JSONDecoder().decode(BrickSearch.Contract.self, from: JSONEncoder().encode(contract))
        #expect(decoded == contract)
        for try await batch in EulerCore.batches(configuration) { #expect(batch.contract == contract) }
    }

    @Test("Wirkungslose Add-ons je Suchweg")
    func ineffectiveAddOns() throws {
        let all = BrickSearch.AddOns(enabled: true, cancellation: true, tripletCount: true, sidePairCapacity: 4, filterStatistics: true, signposts: true)
        let bruteForceDirect = try BrickSearch.Configuration(from: 1, to: 100, algorithm: .bruteForce, mode: .direct)
        #expect(all.ineffective(for: bruteForceDirect) == [.tripletCount, .sidePairCapacity])
        let euclidDirect = try BrickSearch.Configuration(from: 1, to: 100, algorithm: .euclid, mode: .direct)
        #expect(all.ineffective(for: euclidDirect) == [.sidePairCapacity, .filterStatistics])
        let gauss = try BrickSearch.Configuration(from: 1, to: 100, algorithm: .gaussian, mode: .sidePairs)
        #expect(all.ineffective(for: gauss).isEmpty)
        let bruteForceSidePairs = try BrickSearch.Configuration(from: 1, to: 100, algorithm: .bruteForce)
        #expect(all.ineffective(for: bruteForceSidePairs).isEmpty)
        let off = BrickSearch.AddOns(enabled: false, tripletCount: true, filterStatistics: true)
        #expect(off.ineffective(for: euclidDirect).isEmpty)
    }
}

extension LegPair {
    /// Ob das Paar in einem primitiven Ziegel vorkommen kann: keine Kathete `≡ 2 (mod 4)`.
    var fitsPrimitiveBrick: Bool { high.value & 3 != 2 && low.value & 3 != 2 }
}
