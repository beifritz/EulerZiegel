/// Gemeinsame Verwaltung der Seitenpaare eines Suchbereichs.
enum SidePairCollector {
    typealias SidePairs = [Side: [Side]]

    /// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel.
    static func addPair(high: Side, low: Side, pairs: inout SidePairs, bricks: inout [Brick]) {
        for partner in pairs[high, default: []] {
            if low.perfectFaceDiagonal(with: partner) != nil {
                bricks.append(Brick(uncheckedA: high.value, b: low.value, c: partner.value))
            }
        }
        pairs[high, default: []].append(low)
    }

    /// Zählt Seitenpaare und sortiert die gefundenen Ziegel.
    static func finish(pairs: SidePairs, bricks: [Brick], progress: ((Double) -> Void)?) throws -> (sidePairCount: Int, bricks: [Brick]) {
        progress?(1)
        var count = 0
        for partners in pairs.values {
            try Task.checkCancellation()
            count += partners.count
        }
        return (count, bricks.sorted())
    }
}
