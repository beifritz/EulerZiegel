/// Gemeinsame Verwaltung der Seitenpaare eines Suchbereichs.
enum SidePairCollector {
    typealias SidePairs = [[Side]]

    /// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel.
    /// - Parameters:
    ///   - high: Größere Kathete im Bereich.
    ///   - low: Kleinere Kathete des gültigen Seitenpaars.
    ///   - firstEdge: Untergrenze des Bereichs für die Array-Indizierung.
    ///   - pairs: Partnerlisten für die Kanten des Bereichs.
    ///   - bricks: Bisher gefundene Ziegel.
    ///   - capacity: Reservierte Plätze je neu belegter Zeile; 0 deaktiviert die Reservierung.
    /// - Precondition: Das Paar ist gültig und `high` liegt im Array-Bereich.
    static func addPair(high: Side, low: Side, firstEdge: Edge, pairs: inout SidePairs, bricks: inout [Brick], capacity: Int) {
        let index = high.value - firstEdge
        if capacity > 0 && pairs[index].isEmpty {
            // Nur belegte Zeilen erhalten Platz für mehrere Partner.
            pairs[index].reserveCapacity(capacity)
        }
        for partner in pairs[index] {
            if low.perfectFaceDiagonal(with: partner) != nil {
                bricks.append(Brick(uncheckedA: high.value, b: low.value, c: partner.value))
            }
        }
        pairs[index].append(low)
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
