/// Zählt die Tripel bzw. Seitenpaare eines Bereichs.
struct TripletCountAddOn {
    /// Ob gezählt wird.
    let isOn: Bool

    /// Zählt die Einträge aller Partnerzeilen eines SidePairs-Bereichs.
    /// - Parameters:
    ///   - pairs: Partnerlisten des Bereichs.
    ///   - cancellation: Abbruchprüfung während der Zählung, alle 4096 Zeilen.
    /// - Returns: Anzahl der Seitenpaare; 0 bei ausgeschalteter Zählung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    func count(_ pairs: SidePairCollector.SidePairs, cancellation: CancellationAddOn) throws -> Int {
        isOn ? try countRows(pairs, cancellation: cancellation) : 0
    }

    /// Ergebnis für den Bereich.
    /// - Parameter count: Gezählte Tripel.
    /// - Returns: Die Zahl oder nil bei ausgeschalteter Zählung.
    func result(_ count: Int) -> Int? {
        isOn ? count : nil
    }

    /// Nicht eingebettet, damit die Zählung im Profiler als eigener Frame erscheint.
    @inline(never) private func countRows(_ pairs: SidePairCollector.SidePairs, cancellation: CancellationAddOn) throws -> Int {
        var count = 0
        for (index, partners) in pairs.enumerated() {
            if index & 4095 == 0 { try cancellation.check() }
            count += partners.count
        }
        return count
    }
}
