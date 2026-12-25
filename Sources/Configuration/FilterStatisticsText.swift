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

    /// Formatiert belegte Gruppen und berechnet Anteile aus den summierten Rohwerten.
    /// - Parameters:
    ///   - statistics: Aufsummierte Statistik.
    ///   - path: Suchweg des Laufs.
    /// - Returns: Einzeilige Zusammenfassung in der Reihenfolge des Suchwegs.
    static func summary(_ statistics: EulerCore.FilterStatistics, for path: EulerCore.Path) -> String {
        let groups = path.filterGroups.filter { $0.hasSteps(in: statistics) }.map { group in
            let prefix = group.title.map { "\($0): " } ?? ""
            let fields = group.counters.map { counter in
                let value = statistics[keyPath: counter.field]
                let text = "\(counter.label) \(value.formatted(.number))"
                let total = counter.shareOf.reduce(0) { $0 + statistics[keyPath: $1] }
                guard total > 0 else { return text }
                let share = Double(value) / Double(total)
                return "\(text) (\(share.formatted(.percent.precision(.fractionLength(0)))))"
            }
            return prefix + fields.joined(separator: " | ")
        }
        return groups.isEmpty ? String(localized: "keine Schritte") : groups.joined(separator: " | ")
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
