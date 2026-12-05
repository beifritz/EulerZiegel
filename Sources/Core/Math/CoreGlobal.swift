/// Gemeinsame numerische Grenzen und Verträge für die interne Suche.
///
/// Die Suchkonfiguration prüft positive Kanten bis `maximumEdge`.
/// Euklid-Zwischenwerte dürfen größer sein; vor Quadrat- und Summenbildung
/// müssen die jeweiligen Aufrufer deren Darstellbarkeit gewährleisten.
enum CoreGlobal {
    /// Größte Kante, deren doppelte Quadratzahl in `SquareSum` darstellbar ist.
    static let maximumEdge: Edge = Edge(integerSquareRoot(SquareSum.max / 2))
}
