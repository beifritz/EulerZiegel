import Testing
@testable import EulerZiegelCore

@Suite("Suchraumbild")
struct SearchSpaceMapTests {
    /// Alle Brute-Force-Filterkombinationen aus Unterkante, Parität und Residuen.
    private static let bruteForceOptions: [EulerCore.Options] = ["off", "on"].flatMap { bound in
        ["off", "on"].flatMap { parity in
            ["off", "on"].map { residues in EulerCore.Options(["lowerBound": bound, "parity": parity, "residues": residues]) }
        }
    }

    /// Die Zählung je Schicksal entspricht der Einzelberechnung jeder Kantenkombination; deren
    /// Übereinstimmung mit der Filterstatistik eines Laufs prüft `CombinationFateTests.matchesSearch`.
    @Test("Farbanteile und Säulenfarben entsprechen dem Schicksal jeder Kantenkombination",
          arguments: bruteForceOptions)
    func matchesFates(options: EulerCore.Options) throws {
        let minimum: Edge = 10
        let upper: Edge = 250
        let configuration = try EulerCore.Configuration(from: minimum, to: upper, algorithm: .bruteForce, mode: .direct,
                                                         options: options)
        let map = try #require(SearchSpaceMap(configuration: configuration))
        let fates = try #require(EulerCore.CombinationFates(configuration: configuration))
        var counts: [EulerCore.CombinationFate: Int] = [:]
        var fields = 0
        for a in (minimum + 2)...upper {
            for b in (minimum + 1)..<a {
                let column = map.column(a: a, b: b)
                if let pair = fates.pairFate(a: a, b: b) {
                    counts[pair, default: 0] += b - minimum
                    #expect(column == .init(pair), "\(options) (\(a), \(b))")
                } else {
                    var seen: Set<EulerCore.CombinationFate> = []
                    for c in minimum..<b {
                        let fate = fates.fate(a: a, b: b, c: c)
                        counts[fate, default: 0] += 1
                        seen.insert(fate)
                    }
                    let expected: SearchSpaceMap.Column = seen.contains(.brick) ? .brick
                        : seen.contains(.nonPrimitive) ? .nonPrimitive : .pair
                    #expect(column == expected, "\(options) (\(a), \(b))")
                }
                fields += 1
            }
        }
        #expect(map.combinationCounts == counts, "\(options)")
        #expect(map.fieldCounts.values.reduce(0, +) == fields, "\(options)")
        #expect(map.column(a: 240, b: 117) == .brick, "\(options)")
    }

    @Test("Große Obergrenzen zeigen einen Ausschnitt, Felder außerhalb fehlen")
    func truncation() throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 1000, algorithm: .bruteForce, mode: .direct)
        let map = try #require(SearchSpaceMap(configuration: configuration))
        #expect(map.isTruncated)
        #expect(map.upper == SearchSpaceMap.maximumEdge)
        #expect(map.column(a: 251, b: 100) == nil)
        #expect(map.column(a: 100, b: 1) == nil)
        #expect(map.column(a: 3, b: 2) != nil)
    }

    @Test("Suchwege ohne Schicksalsberechnung liefern kein Bild")
    func unsupportedPath() throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 100, algorithm: .gaussian)
        #expect(SearchSpaceMap(configuration: configuration) == nil)
    }
}
