import EulerZiegelCore
import Foundation

/// Gemeinsame Textdarstellung der Filterstatistik für CLI und GUI.
enum FilterStatisticsText {
    /// Zeigt die Fortschrittszähler des gestarteten Suchwegs nach den ersten Schritten.
    static func progress(_ statistics: EulerCore.FilterStatistics, for path: EulerCore.Path) -> String? {
        let counters = path.filterGroups.filter { $0.hasSteps(in: statistics) }
            .flatMap(\.counters).filter(\.showsProgress)
        guard !counters.isEmpty else { return nil }
        return counters.map { "\($0.label) \(statistics[keyPath: $0.field].formatted(.number))" }
            .joined(separator: " | ")
    }

    /// Ein Zähler einer belegten Gruppe mit Rohwert und Anteil an seiner Bezugsgröße.
    struct Row: Identifiable, Equatable {
        /// Position in der Ausgabereihenfolge des Suchwegs.
        let id: Int
        /// Position der Gruppe im Suchweg.
        let group: Int
        /// Überschrift der Gruppe, sofern sie eine hat.
        let groupTitle: String?
        let label: String
        let value: Int
        /// Anteil an der Summe der Bezugsfelder; nil ohne Bezugsgröße oder bei Bezugsgröße 0.
        let share: Double?
        /// Verhältnis zu allen Kantenkombinationen der gelieferten Bereiche (`combinations(in:minimum:)`); nil ohne Kombinationszahl.
        var combinationShare: Double? = nil
    }

    /// Anzahl aller Kantenkombinationen a > b > c ≥ `minimum` mit größter Kante a im Bereich: der naive
    /// Suchraum, gegen den sich die Arbeit eines Suchwegs messen lässt.
    ///
    /// Je größter Kante a gibt es C(a − m, 2) Paare b > c ≥ m; über den Bereich s…e
    /// summiert ergibt das C(e − m + 1, 3) − C(s − m, 3). Als `Double`, weil die Zahl schon bei
    /// a um 4 · 10⁶ `Int` überschreitet; für Anteile genügt die Näherung.
    /// - Parameters:
    ///   - range: Bereich größter Kanten.
    ///   - minimum: Globale Untergrenze aller Kanten (`Configuration.edges.lowerBound`).
    /// - Returns: Anzahl der Kantenkombinationen, 0 für Bereiche unterhalb von `minimum + 2`.
    static func combinations(in range: ClosedRange<Edge>, minimum: Edge) -> Double {
        func choose3(_ n: Int) -> Double {
            n < 3 ? 0 : Double(n) * Double(n - 1) * Double(n - 2) / 6
        }
        return choose3(range.upperBound - minimum + 1) - choose3(max(range.lowerBound - minimum, 0))
    }

    /// Ein Abschnitt des Kombinationsbalkens: Kantenkombinationen mit demselben Schicksal.
    struct CombinationSegment: Identifiable, Equatable {
        /// Schicksal der Kantenkombinationen in der Reihenfolge des Balkens.
        enum Kind: Int, CaseIterable {
            case lowerBound, parity, residue, square, primitive, pairCheck, savedPairCheck, nonPrimitive, brick, untouched

            /// Bezeichnung in Legende und Liste.
            var label: String {
                switch self {
                case .lowerBound: String(localized: "Unterkante")
                case .parity: String(localized: "Parität")
                case .residue: String(localized: "Residuen")
                case .square: String(localized: "Quadratprüfung")
                case .primitive: String(localized: "Kathete ≡ 2 (mod 4)")
                case .pairCheck: String(localized: "Paarprüfung ohne Ziegel")
                case .savedPairCheck: String(localized: "Gesparte Paarprüfungen")
                case .nonPrimitive: String(localized: "ggT > 1 verworfen")
                case .brick: String(localized: "Ziegel")
                case .untouched: String(localized: "Nicht angefasst")
                }
            }
        }

        var id: Kind { kind }
        let kind: Kind
        /// Anzahl der Kantenkombinationen.
        let value: Double
        /// Anteil an allen Kantenkombinationen im Bereich.
        let share: Double
    }

    /// Teilt alle Kantenkombinationen nach ihrem Schicksal auf (gewichtete Filterstatistik).
    ///
    /// Die Filter verwerfen je Schritt viele Kombinationen auf einmal, z. B. ein gescheitertes
    /// Paar (a, b) alle c darunter. Paarprüfungen der Seitenpaartabelle betreffen je eine
    /// Kombination. Was kein Zähler erfasst, bleibt „nicht angefasst“: Seitenpaar-Wege
    /// kombinieren nur eingetragene Partner. Die Aufteilung hängt nur von den Feldern ab,
    /// nicht vom Suchweg.
    /// - Parameters:
    ///   - statistics: Aufsummierte Statistik.
    ///   - combinations: Kantenkombinationen der Bereiche, aus denen die Statistik stammt.
    /// - Returns: Abschnitte mit Kombinationen in fester Reihenfolge; leer ohne Kombinationen.
    static func combinationSegments(_ statistics: EulerCore.FilterStatistics, combinations: Double) -> [CombinationSegment] {
        guard combinations > 0 else { return [] }
        let hits = statistics.pairHits + statistics.nonPrimitiveHits
        var values: [(CombinationSegment.Kind, Double)] = [
            (.lowerBound, statistics.lowerBoundCombinations),
            (.parity, statistics.parityCombinations),
            (.residue, statistics.residueCombinations),
            (.square, statistics.squareCombinations),
            (.primitive, statistics.primitiveCombinations),
            // Treffer sind Teil der Paarprüfungen; Brute Force direkt meldet nur Treffer.
            (.pairCheck, Double(max(statistics.pairChecks - hits, 0))),
            (.savedPairCheck, Double(statistics.primitiveSavedPairChecks)),
            (.nonPrimitive, Double(statistics.nonPrimitiveHits)),
            (.brick, Double(statistics.pairHits))
        ]
        // Kombinationen und Gewichte sind getrennt summierte `Double`-Werte; ab etwa 10¹⁶ weicht ihre
        // Differenz um wenige Einheiten ab. Ein so kleiner Rest gilt als 0, sonst flackert die Zeile.
        let rest = combinations - values.reduce(0) { $0 + $1.1 }
        values.append((.untouched, rest > combinations * 1e-9 ? rest : 0))
        return values.filter { $0.1 > 0 }.map { CombinationSegment(kind: $0.0, value: $0.1, share: $0.1 / combinations) }
    }

    /// Verhältnis zu allen Kantenkombinationen mit genau drei gültigen Stellen, damit die Breite
    /// während des Laufs nicht springt: „25,0 %“, „0,0251 %“, darunter als Zehnerpotenz „2,41 · 10⁻¹³ %“.
    /// - Parameter share: Anteil zwischen 0 und 1.
    /// - Returns: Prozenttext.
    static func combinationShareText(_ share: Double) -> String {
        guard share > 0 else { return 0.0.formatted(.percent) }
        guard share < 1e-4 else { return share.formatted(.percent.precision(.significantDigits(3))) }
        let percent = share * 100
        var exponent = Int(floor(log10(percent)))
        var mantissa = ((percent / pow(10, Double(exponent))) * 100).rounded() / 100
        if mantissa >= 10 {
            mantissa /= 10
            exponent += 1
        }
        let superscript = String(String(exponent).map { character in
            switch character {
            case "-": "⁻"
            case "0": "⁰"
            case "1": "¹"
            case "2": "²"
            case "3": "³"
            case "4": "⁴"
            case "5": "⁵"
            case "6": "⁶"
            case "7": "⁷"
            case "8": "⁸"
            default: "⁹"
            }
        })
        // Geschütztes Leerzeichen vor „%“ wie beim Prozentformat.
        return "\(mantissa.formatted(.number.precision(.fractionLength(2)))) · 10\(superscript)\u{00A0}%"
    }

    /// Zähler der belegten Gruppen in der Reihenfolge des Suchwegs; Grundlage für Text und Diagramm.
    /// - Parameters:
    ///   - statistics: Aufsummierte Statistik.
    ///   - path: Suchweg des Laufs.
    ///   - combinations: Kantenkombinationen der Bereiche, aus denen die Statistik stammt; nil ohne Kombinationsbezug.
    /// - Returns: Alle Zähler der Gruppen mit mindestens einem Schritt, auch Zähler mit 0.
    static func rows(_ statistics: EulerCore.FilterStatistics, for path: EulerCore.Path, combinations: Double? = nil) -> [Row] {
        var rows: [Row] = []
        for (index, group) in path.filterGroups.enumerated() where group.hasSteps(in: statistics) {
            for counter in group.counters {
                let value = statistics[keyPath: counter.field]
                let total = counter.shareOf.reduce(0) { $0 + statistics[keyPath: $1] }
                rows.append(Row(id: rows.count, group: index, groupTitle: group.title, label: counter.label,
                                value: value, share: total > 0 ? Double(value) / Double(total) : nil,
                                combinationShare: combinations.flatMap { $0 > 0 ? Double(value) / $0 : nil }))
            }
        }
        return rows
    }

    /// Formatiert belegte Gruppen und berechnet Anteile aus den summierten Rohwerten.
    /// - Parameters:
    ///   - statistics: Aufsummierte Statistik.
    ///   - path: Suchweg des Laufs.
    /// - Returns: Einzeilige Zusammenfassung in der Reihenfolge des Suchwegs.
    static func summary(_ statistics: EulerCore.FilterStatistics, for path: EulerCore.Path) -> String {
        let rows = rows(statistics, for: path)
        let groups = Dictionary(grouping: rows, by: \.group).sorted { $0.key < $1.key }.map { _, rows in
            let prefix = rows.first?.groupTitle.map { "\($0): " } ?? ""
            return prefix + rows.map(text).joined(separator: " | ")
        }
        return groups.isEmpty ? String(localized: "keine Schritte") : groups.joined(separator: " | ")
    }

    /// Zähler mit Wert und, falls vorhanden, gerundetem Anteil, z. B. „Parität 40 (25 %)“.
    static func text(_ row: Row) -> String {
        let text = "\(row.label) \(row.value.formatted(.number))"
        guard let share = row.share else { return text }
        return "\(text) (\(share.formatted(.percent.precision(.fractionLength(0)))))"
    }

    /// Hinweis, wenn die Statistik eingeschaltet ist, der Suchweg sie aber nicht liefert.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Hinweistext oder nil, wenn keine Einschränkung besteht.
    static func unavailableHint(for profile: RunProfile) -> String? {
        CapabilityText.ineffective(profile).contains(.filterStatistics) ? String(localized: "nur bei \(CapabilityText.paths(supporting: .filterStatistics)) verfügbar") : nil
    }
}

private extension EulerCore.FilterGroup {
    func hasSteps(in statistics: EulerCore.FilterStatistics) -> Bool {
        counters.contains { statistics[keyPath: $0.field] > 0 }
    }
}
