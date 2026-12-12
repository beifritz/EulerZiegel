/// Gemeinsame Verwaltung der Seitenpaare eines Suchbereichs.
enum SidePairCollector {
    typealias SidePairs = [[Side]]

    /// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel;
    /// die Zeilenvorbereitung übernehmen die Hooks.
    /// - Parameters:
    ///   - pair: Gültiges Seitenpaar, dessen größere Kathete im Bereich liegt.
    ///   - firstEdge: Untergrenze des Bereichs für die Array-Indizierung.
    ///   - pairs: Partnerlisten für die Kanten des Bereichs.
    ///   - bricks: Bisher gefundene Ziegel.
    ///   - hooks: Add-ons des Suchwegs.
    /// - Precondition: Das Paar ist gültig und `pair.high` liegt im Array-Bereich.
    @inline(__always)
    static func addPair<H: SearchHooks>(_ pair: LegPair, firstEdge: Edge, pairs: inout SidePairs, bricks: inout [Brick], hooks: H) {
        let index = pair.high.value - firstEdge
        hooks.reserve(&pairs[index])
        for partner in pairs[index] {
            if pair.low.perfectFaceDiagonal(with: partner) != nil {
                bricks.append(Brick(uncheckedPair: pair, c: partner))
            }
        }
        pairs[index].append(pair.low)
    }
}
