/// Zahlenvertrag für geprüfte Suchaufträge und öffentliche Ziegel und Tripel.
/// Der Core setzt eine Plattform mit mindestens 64 Bit breitem `Int` voraus.
///
/// `BrickSearchConfiguration` und `Triplet` prüfen positive Kanten bis
/// `maximumEdge`. Bereichsenden und Array-Indizes sind Teil dieser Grenzen;
/// Workerzahl und Bereichsgröße sind unabhängig davon positive `Int`-Werte.
///
/// Für zwei geprüfte Kanten passen ihre Quadratsumme in `SquareSum` und ihre
/// ganzzahlige Flächendiagonale in `Int`. Ein Euklid-Parameter `m` ist höchstens
/// die vierte Wurzel von `2 * maximumEdge²`. Damit sind auch `m²`, `n²` und
/// `2 * m * n` in `Int` darstellbar. Primitive Katheten können die Suchgrenze
/// überschreiten; erst nach Begrenzung auf die Suchkanten dürfen ihre Quadrate
/// als gültige Flächensumme vorausgesetzt werden. Skalierungsfaktoren werden
/// vor der Multiplikation durch die jeweilige Bereichsobergrenze begrenzt.
///
/// Diese Grenzen garantieren weder verfügbaren Speicher noch die praktische
/// Ausführbarkeit großer Suchräume oder die Darstellbarkeit beliebiger Mengen
/// von Ergebnissen in einem `Int`-Zähler.
enum CoreGlobal {
    /// Größte Suchkante, deren doppelte Quadratzahl in `SquareSum` passt.
    static let maximumEdge: Edge = Edge(integerSquareRoot(SquareSum.max / 2))
}
