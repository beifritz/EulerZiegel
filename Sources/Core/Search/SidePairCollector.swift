/// Gemeinsame Verwaltung der Seitenpaare eines Suchbereichs.
enum SidePairCollector {
    typealias SidePairs = [[Side]]

    /// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel.
    /// - Parameters:
    ///   - pair: Gültiges Seitenpaar, dessen größere Kathete im Bereich liegt.
    ///   - firstEdge: Untergrenze des Bereichs für die Array-Indizierung.
    ///   - pairs: Partnerlisten für die Kanten des Bereichs.
    ///   - bricks: Bisher gefundene Ziegel.
    ///   - capacity: Reservierte Plätze je neu belegter Zeile; 0 deaktiviert die Reservierung.
    /// - Precondition: Das Paar ist gültig und `pair.high` liegt im Array-Bereich.
    static func addPair(_ pair: LegPair, firstEdge: Edge, pairs: inout SidePairs, bricks: inout [Brick], capacity: Int) {
        let index = pair.high.value - firstEdge
        if capacity > 0 && pairs[index].isEmpty {
            // Nur belegte Zeilen erhalten Platz für mehrere Partner.
            pairs[index].reserveCapacity(capacity)
        }
        for partner in pairs[index] {
            if pair.low.perfectFaceDiagonal(with: partner) != nil {
                bricks.append(Brick(uncheckedPair: pair, c: partner))
            }
        }
        pairs[index].append(pair.low)
    }

    /// Zählt Seitenpaare und gibt die gefundenen Ziegel zurück.
    /// - Parameters:
    ///   - pairs: Partnerlisten für den Bereich.
    ///   - bricks: Gefundene Ziegel ohne festgelegte Reihenfolge.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands.
    ///   - countTriplets: Zählt Seitenpaare, wenn eingeschaltet.
    /// - Returns: Optionale Anzahl der Seitenpaare und gefundene Ziegel.
    /// - Throws: `CancellationError` bei Task-Abbruch während der Zählung.
    static func finish(pairs: SidePairs, bricks: [Brick], progress: ((Double) -> Void)?, countTriplets: Bool) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        progress?(1)
        guard countTriplets else { return (nil, bricks) }
        var count = 0
        for (index, partners) in pairs.enumerated() {
            if index & 4095 == 0 { try Task.checkCancellation() }
            count += partners.count
        }
        return (count, bricks)
    }
}
