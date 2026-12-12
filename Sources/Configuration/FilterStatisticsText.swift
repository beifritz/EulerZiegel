import EulerZiegelCore
import Foundation

/// Gemeinsame Textdarstellung der Brute-Force-Filterstatistik für CLI und GUI.
enum FilterStatisticsText {
    /// Fasst die Statistik mit Anteilen an den Kandidaten zusammen.
    /// - Parameter statistics: Aufsummierte Filterstatistik.
    /// - Returns: Einzeilige Zusammenfassung, z. B. `Kandidaten 100 | Parität 25 (25 %) | …`.
    static func summary(_ statistics: BrickSearchFilterStatistics) -> String {
        func share(_ value: Int) -> String {
            guard statistics.candidates > 0 else { return "" }
            let fraction = Double(value) / Double(statistics.candidates)
            return " (\(fraction.formatted(.percent.precision(.fractionLength(0)))))"
        }
        return "Kandidaten \(statistics.candidates.formatted(.number))"
            + " | Parität \(statistics.parityRejected.formatted(.number))\(share(statistics.parityRejected))"
            + " | Residuen \(statistics.residueRejected.formatted(.number))\(share(statistics.residueRejected))"
            + " | Quadratprüfungen \(statistics.squareChecks.formatted(.number))\(share(statistics.squareChecks))"
            + " | Treffer \(statistics.hits.formatted(.number))"
    }

    /// Hinweis, wenn die Statistik eingeschaltet ist, der Suchweg sie aber nicht liefert.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Hinweistext oder nil, wenn keine Einschränkung besteht.
    static func unavailableHint(for profile: RunProfile) -> String? {
        guard profile.addOns.enabled, profile.addOns.path.filterStatistics, profile.search.algorithm != .bruteForce else { return nil }
        return "nur bei Brute Force verfügbar"
    }
}
