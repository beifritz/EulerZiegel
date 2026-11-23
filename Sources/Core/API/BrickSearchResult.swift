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
