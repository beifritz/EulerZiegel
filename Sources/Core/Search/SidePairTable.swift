/// Seitenpaartabelle eines Suchbereichs mit den daraus gefundenen Ziegeln.
///
/// Gemeinsames Gerüst aller SidePairs-Suchwege: Eine `SidePairSource` trägt jedes
/// Seitenpaar genau einmal ein; `add` prüft es sofort gegen alle bisherigen
/// Partner derselben größten Kante.
struct SidePairTable {
    /// Partnerlisten je größter Kante des Bereichs.
    typealias Rows = [[Side]]

    /// Untergrenze des Bereichs für die Array-Indizierung.
    let firstEdge: Edge
    /// Kleinere Katheten je größter Kante, Index `a − firstEdge`.
    var rows: Rows
    /// Bisher gefundene Ziegel ohne festgelegte Reihenfolge.
    var bricks: [Brick] = []

    /// Legt eine leere Tabelle für einen Bereich größter Kanten an.
    /// - Parameter range: Bereich der größten Kante.
    init(range: ClosedRange<Edge>) {
        firstEdge = range.lowerBound
        rows = Rows(repeating: [], count: range.count)
    }

    /// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel;
    /// die Zeilenvorbereitung übernehmen die Hooks.
    /// - Parameters:
    ///   - pair: Gültiges Seitenpaar, dessen größere Kathete im Bereich liegt.
    ///   - hooks: Add-ons des Suchwegs.
    /// - Precondition: Das Paar ist gültig und `pair.high` liegt im Bereich.
    @inline(__always)
    mutating func add<H: SearchHooks>(_ pair: LegPair, hooks: H) {
        let index = pair.high.value - firstEdge
        hooks.reserve(&rows[index])
        for partner in rows[index] {
            if pair.low.perfectFaceDiagonal(with: partner) != nil {
                bricks.append(Brick(uncheckedPair: pair, c: partner))
            }
        }
        rows[index].append(pair.low)
    }

    /// Gemeinsamer Ablauf eines SidePairs-Bereichs: Tabelle anlegen, Paare der
    /// Quelle eintragen, Seitenpaare über die Hooks zählen.
    ///
    /// Quelle und Hooks sind Typparameter, damit die innerste Schleife je
    /// Kombination spezialisiert wird.
    /// - Parameters:
    ///   - range: Bereich der größten Kante.
    ///   - source: Paarquelle des Verfahrens.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    @inline(__always)
    static func scan<P: SidePairSource, H: SearchHooks>(_ range: ClosedRange<Edge>, source: P, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var table = SidePairTable(range: range)
        try source.collect(into: &table, hooks: hooks)
        return (try hooks.finish(pairs: table.rows), table.bricks)
    }
}

/// Paarquelle eines SidePairs-Suchwegs für einen Bereich größter Kanten.
protocol SidePairSource {
    /// Trägt jedes gültige Seitenpaar mit größerer Kathete im Bereich genau einmal ein.
    ///
    /// Die Quelle meldet ihren Fortschritt selbst über `hooks.step`.
    /// - Parameters:
    ///   - table: Tabelle des Bereichs.
    ///   - hooks: Add-ons des Suchwegs.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    func collect<H: SearchHooks>(into table: inout SidePairTable, hooks: H) throws
}
