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
    }

    /// Zähler der belegten Gruppen in der Reihenfolge des Suchwegs; Grundlage für Text und Diagramm.
    /// - Parameters:
    ///   - statistics: Aufsummierte Statistik.
    ///   - path: Suchweg des Laufs.
    /// - Returns: Alle Zähler der Gruppen mit mindestens einem Schritt, auch Zähler mit 0.
    static func rows(_ statistics: EulerCore.FilterStatistics, for path: EulerCore.Path) -> [Row] {
        var rows: [Row] = []
        for (index, group) in path.filterGroups.enumerated() where group.hasSteps(in: statistics) {
            for counter in group.counters {
                let value = statistics[keyPath: counter.field]
                let total = counter.shareOf.reduce(0) { $0 + statistics[keyPath: $1] }
                rows.append(Row(id: rows.count, group: index, groupTitle: group.title, label: counter.label,
                                value: value, share: total > 0 ? Double(value) / Double(total) : nil))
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
