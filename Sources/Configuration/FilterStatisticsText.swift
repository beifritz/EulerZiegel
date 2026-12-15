import EulerZiegelCore
import Foundation

/// Gemeinsame Textdarstellung der Filterstatistik für CLI und GUI.
enum FilterStatisticsText {
    /// Verdichtet die belegte Zählergruppe für die laufende Fortschrittszeile.
    /// - Parameter statistics: Summe der abgeschlossenen Bereiche.
    /// - Returns: Prüfungen und Treffer oder nil, solange keine Schritte vorliegen.
    static func progress(_ statistics: BrickSearchFilterStatistics) -> String? {
        if statistics.candidates > 0 {
            return "Kandidaten \(statistics.candidates.formatted(.number)) | Treffer \(statistics.hits.formatted(.number))"
        }
        guard statistics.pairChecks > 0 || statistics.pairHits > 0 || statistics.scales > 0 else { return nil }
        return "Paarprüfungen \(statistics.pairChecks.formatted(.number)) | Treffer \(statistics.pairHits.formatted(.number))"
    }

    /// Fasst die Statistik zusammen; gezeigt wird jede Gruppe, die der Suchweg gefüllt hat
    /// (Brute Force: Kandidaten, Gauß: Skalierungen, sonst Paarprüfungen; Primitivsuche),
    /// ohne nach Verfahren zu unterscheiden.
    /// - Parameter statistics: Aufsummierte Statistik.
    /// - Returns: Einzeilige Zusammenfassung, z. B. `Kandidaten 100 | Parität 25 (25 %) | …`.
    static func summary(_ statistics: BrickSearchFilterStatistics) -> String {
        func count(_ value: Int) -> String { value.formatted(.number) }
        func share(_ value: Int, of total: Int) -> String {
            guard total > 0 else { return "" }
            return " (\((Double(value) / Double(total)).formatted(.percent.precision(.fractionLength(0)))))"
        }
        var groups: [String] = []
        if statistics.candidates > 0 {
            let total = statistics.candidates
            groups.append("Kandidaten \(count(total))"
                + " | Parität \(count(statistics.parityRejected))\(share(statistics.parityRejected, of: total))"
                + " | Residuen \(count(statistics.residueRejected))\(share(statistics.residueRejected, of: total))"
                + " | Quadratprüfungen \(count(statistics.squareChecks))\(share(statistics.squareChecks, of: total))"
                + " | Treffer \(count(statistics.hits))")
        }
        if statistics.scales > 0 {
            groups.append("Skalierungen \(count(statistics.scales))"
                + " | unbrauchbar \(count(statistics.unusableScales))\(share(statistics.unusableScales, of: statistics.scales))"
                + " | Masken \(count(statistics.masks))"
                + " | verworfen \(count(statistics.rejectedMasks))\(share(statistics.rejectedMasks, of: statistics.masks))"
                + " | Partner \(count(statistics.partners))"
                + " | größer als a \(count(statistics.largerPartners))"
                + " | unter Untergrenze \(count(statistics.rejectedPartners))"
                + " | Paarprüfungen \(count(statistics.pairChecks))"
                + " | Treffer \(count(statistics.pairHits))")
        } else if statistics.pairChecks > 0 || statistics.pairHits > 0 {
            // Euklid side-pairs: nur Paarprüfungen und Treffer.
            groups.append("Paarprüfungen \(count(statistics.pairChecks)) | Treffer \(count(statistics.pairHits))")
        }
        let primitive = statistics.primitiveSkippedEdges + statistics.primitiveSkippedPairs
            + statistics.primitiveSavedPairChecks + statistics.nonPrimitiveHits
        if primitive > 0 {
            // Wirkungsgrad: gesparter Anteil an den Paarprüfungen ohne Paritätsaufteilung.
            let saved = statistics.primitiveSavedPairChecks
            groups.append("Primitiv: Kanten übersprungen \(count(statistics.primitiveSkippedEdges))"
                + " | Paare ≡ 2 (mod 4) \(count(statistics.primitiveSkippedPairs))"
                + " | Paarprüfungen gespart \(count(saved))\(share(saved, of: saved + statistics.pairChecks))"
                + " | ggT > 1 verworfen \(count(statistics.nonPrimitiveHits))")
        }
        return groups.isEmpty ? "keine Schritte" : groups.joined(separator: " | ")
    }

    /// Hinweis, wenn die Statistik eingeschaltet ist, der Suchweg sie aber nicht liefert.
    /// - Parameter profile: Laufprofil.
    /// - Returns: Hinweistext oder nil, wenn keine Einschränkung besteht.
    static func unavailableHint(for profile: RunProfile) -> String? {
        CapabilityText.ineffective(profile).contains(.filterStatistics) ? "nur bei \(CapabilityText.paths(supporting: .filterStatistics)) verfügbar" : nil
    }
}
