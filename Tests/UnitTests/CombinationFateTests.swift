import Testing
@testable import EulerZiegelCore

@Suite("Schicksal je Kantenkombination")
struct CombinationFateTests {
    /// Alle Brute-Force-Filterkombinationen aus Unterkante, Parität und Residuen.
    private static let bruteForceOptions: [EulerCore.Options] = ["off", "on"].flatMap { bound in
        ["off", "on"].flatMap { parity in
            ["off", "on"].map { residues in EulerCore.Options(["lowerBound": bound, "parity": parity, "residues": residues]) }
        }
    }

    @Test("Brute Force direkt: Schicksale entsprechen Filterstatistik und Funden eines Laufs",
          arguments: bruteForceOptions, [1, 10])
    func matchesSearch(options: EulerCore.Options, minEdge: Edge) async throws {
        let upper: Edge = 250
        let configuration = try EulerCore.Configuration(from: minEdge, to: upper, algorithm: .bruteForce, mode: .direct,
                                                         options: options, workers: 2, rangeSize: 37)
        let fates = try #require(EulerCore.CombinationFates(configuration: configuration))
        var counts: [EulerCore.CombinationFate: Int] = [:]
        var classified: Set<Brick> = []
        for a in (minEdge + 2)...upper {
            for b in (minEdge + 1)..<a {
                for c in minEdge..<b {
                    let fate = fates.fate(a: a, b: b, c: c)
                    counts[fate, default: 0] += 1
                    if fate == .brick { classified.insert(Brick(uncheckedA: a, b: b, c: c)) }
                }
            }
        }

        var statistics = EulerCore.FilterStatistics()
        var found: Set<Brick> = []
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, filterStatistics: true)) {
            statistics = statistics + (batch.filterStatistics ?? .init())
            found.formUnion(batch.bricks)
        }

        let context = "\(options) ab \(minEdge)"
        #expect(Double(counts[.lowerBound, default: 0]) == statistics.lowerBoundCombinations, "\(context)")
        #expect(Double(counts[.parity, default: 0]) == statistics.parityCombinations, "\(context)")
        #expect(Double(counts[.residue, default: 0]) == statistics.residueCombinations, "\(context)")
        #expect(Double(counts[.square, default: 0]) == statistics.squareCombinations, "\(context)")
        #expect(counts[.nonPrimitive, default: 0] == statistics.nonPrimitiveHits, "\(context)")
        #expect(classified == found, "\(context)")
        #expect(!found.isEmpty)
    }

    @Test("Ein scheiterndes Paar gibt allen c sein Schicksal, Ziegel liegen nur in ganzzahligen Paaren",
          arguments: bruteForceOptions)
    func pairFate(options: EulerCore.Options) throws {
        let minEdge: Edge = 5
        let configuration = try EulerCore.Configuration(from: minEdge, to: 120, algorithm: .bruteForce, mode: .direct, options: options)
        let fates = try #require(EulerCore.CombinationFates(configuration: configuration))
        var integerPairs = 0
        for a in (minEdge + 2)...120 {
            for b in (minEdge + 1)..<a {
                let pair = fates.pairFate(a: a, b: b)
                if pair == nil { integerPairs += 1 }
                for c in minEdge..<b {
                    let fate = fates.fate(a: a, b: b, c: c)
                    if let pair {
                        #expect(fate == pair, "\(options) (\(a), \(b), \(c))")
                    }
                }
            }
        }
        #expect(integerPairs > 0)
        let wide = try EulerCore.Configuration(from: 1, to: 240, algorithm: .bruteForce, mode: .direct, options: options)
        #expect(try #require(EulerCore.CombinationFates(configuration: wide)).pairFate(a: 240, b: 117) == nil)
    }

    @Test("Der erste Ziegel (240, 117, 44) ist ein Fund", arguments: bruteForceOptions)
    func firstBrick(options: EulerCore.Options) throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 240, algorithm: .bruteForce, mode: .direct, options: options)
        let fates = try #require(EulerCore.CombinationFates(configuration: configuration))
        #expect(fates.fate(a: 240, b: 117, c: 44) == .brick)
        #expect(fates.fate(a: 480, b: 234, c: 88) == .nonPrimitive)
    }

    @Test("Nur Brute Force direkt berechnet Schicksale")
    func capability() throws {
        #expect(EulerCore.Path.all.filter(\.classifiesCombinations).map(\.id) == ["brute-force/direct"])
        for path in EulerCore.Path.all where !path.classifiesCombinations {
            let configuration = try EulerCore.Configuration(from: 1, to: 100, algorithm: path.algorithm, mode: path.mode)
            #expect(EulerCore.CombinationFates(configuration: configuration) == nil, "\(path.id)")
        }
    }
}
