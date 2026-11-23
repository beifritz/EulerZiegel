/// Ergebnis eines abgeschlossenen, disjunkten Suchbereichs.
public struct BrickSearchBatch: Sendable {
    /// Bereich der bearbeiteten größten Kanten.
    public let edges: ClosedRange<Int>
    /// In diesem Bereich gefundene Ziegel.
    public let bricks: [Brick]
    /// Zugeordnete Tripelanzahl; bei direkter Brute Force nil.
    public let tripletCount: Int?
}

/// Ziegel und die während desselben Suchlaufs erfasste Tripelanzahl.
public struct BrickSearchResult: Sendable {
    /// Kanonisch sortierte Euler-Ziegel ohne Duplikate.
    public let bricks: [Brick]

    /// Anzahl erzeugter Tripel einschließlich Skalierungen mit beiden Katheten im Suchbereich.
    /// Die Hypotenuse ist nicht durch den Kantenbereich begrenzt.
    /// Bei direkter Brute Force nil.
    /// Im SidePairs-Modus werden auch Brute-Force-Seitenpaare gezählt.
    public let tripletCount: Int?
}
