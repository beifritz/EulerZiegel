/// Einhängepunkte für Add-ons eines Suchwegs.
///
/// Ein Suchweg ist generisch über seine Hooks und wird je Variante getrennt
/// spezialisiert: `NoHooks` ergibt die Grundfunktion ohne Zusatzarbeit,
/// `AddOns.RuntimeHooks` bündelt alle äußeren Add-ons mit Laufzeitschaltern
/// (je Add-on ein Typ unter `AddOns/`). Add-ons dürfen
/// Ergebnisse nicht verändern; sie beobachten, steuern den Abbruch oder
/// reservieren Speicher.
protocol SearchHooks: SidePairReservation {
    /// Meldet einen Schleifenschritt; Abbruch und Fortschritt wählen ihren Takt selbst.
    /// - Parameters:
    ///   - offset: Nullbasierte Position im Bereich.
    ///   - total: Anzahl der Schritte im Bereich.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    func step(_ offset: Int, of total: Int) throws

    /// Meldet einen Schritt einer inneren Schleife; nur Abbruch, gleicher Takt.
    /// - Parameter index: Nullbasierte Position in der inneren Schleife.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    func checkpoint(_ index: Int) throws

    /// Prüft den Abbruch und meldet bei wenigen äußeren Schritten die Position im b-Intervall.
    func partner(_ offset: Int, of span: Int) throws

    /// Ob ein Suchweg mit eigener Zählung Tripel zählen soll.
    var countsTriplets: Bool { get }

    /// Schließt einen Bereich mit selbst gezählten Tripeln ab.
    /// - Parameter count: Gezählte Tripel; ohne `countsTriplets` bedeutungslos.
    /// - Returns: Anzahl der Tripel, sofern gezählt.
    func finish(count: Int) -> Int?

    /// Zählt einen Schritt der Filterstatistik; nur beobachtend.
    ///
    /// Nicht mutierend, damit der Compiler die Schalterabfrage aus der inneren
    /// Schleife ziehen kann; gezählt wird in einem Referenzobjekt.
    /// - Parameter event: Art des Schritts.
    func countFilter(_ event: FilterEvent)

    /// Zählt mehrere gleiche Schritte auf einmal, z. B. per Schrittweite übersprungene Paare.
    /// - Parameters:
    ///   - event: Art des Schritts.
    ///   - times: Anzahl, nicht negativ.
    func countFilter(_ event: FilterEvent, times: Int)

    /// Zählt Kantenkombinationen a > b > c, die ein Filterschritt auf einmal verwirft (gewichtete
    /// Filterstatistik); nur beobachtend.
    /// - Parameters:
    ///   - cause: Filterschritt, der die Kombinationen verwirft.
    ///   - count: Anzahl der Kombinationen, nicht negativ.
    func countCombinations(_ cause: CombinationCause, _ count: Int)

    /// Ob die Filterstatistik zählt. Nachträgliche Zählungen über ganze Tabellen fragen dies
    /// vorher ab, weil der Compiler solche Schleifen trotz leerem `countFilter` nicht streicht.
    var countsFilterSteps: Bool { get }
}

/// Beobachtbare Schritte der Filterstatistik.
enum FilterEvent: Int, CaseIterable {
    case candidate, lowerBoundRejected, parityRejected, residueRejected, squareCheck, hit
    case scale, unusableScale, mask, rejectedMask, partner, largerPartner, rejectedPartner, pairCheck, pairHit
    case primitiveSkippedEdge, primitiveSkippedPair, primitiveSavedPairCheck, nonPrimitiveHit
}

/// Filterschritte der gewichteten Filterstatistik, die Kantenkombinationen verwerfen.
///
/// Jede Kombination a > b > c zählt bei genau einem Schritt: dem ersten, der sie im Ablauf des
/// Suchwegs ausschließt. Scheitert ein Paar (a, b), verwirft es alle c darunter.
enum CombinationCause: Int, CaseIterable {
    case lowerBound, parity, residue, square, primitive
}

/// Anzahl der Kantenkombinationen a > b > c ≥ `minimum` einer festen Kante a mit b < `bound`.
/// - Parameters:
///   - bound: Obere Grenze für b, ausschließlich.
///   - minimum: Untergrenze aller Kanten.
/// - Returns: C(bound − minimum, 2), 0 unterhalb von `minimum + 2`.
@inline(__always)
func combinations(below bound: Edge, minimum: Edge) -> Int {
    let count = bound - minimum
    return count > 1 ? count * (count - 1) / 2 : 0
}

/// Grundfunktion ohne Add-ons; alle Einhängepunkte entfallen nach dem Einbetten.
struct NoHooks: SearchHooks {
    @inline(__always) func partner(_ offset: Int, of span: Int) throws {}
    @inline(__always) func step(_ offset: Int, of total: Int) throws {}
    @inline(__always) func checkpoint(_ index: Int) throws {}
    @inline(__always) var countsTriplets: Bool { false }
    @inline(__always) func reserve(_ row: inout [Side]) {}
    @inline(__always) func finish(count: Int) -> Int? { nil }
    @inline(__always) func countFilter(_ event: FilterEvent) {}
    @inline(__always) func countFilter(_ event: FilterEvent, times: Int) {}
    @inline(__always) func countCombinations(_ cause: CombinationCause, _ count: Int) {}
    @inline(__always) var countsFilterSteps: Bool { false }
}

/// Hooks ohne Prüfungen innerhalb einer Kante: `partner` und `checkpoint` entfallen.
///
/// Für kurze Partnerschleifen, die in wenigen Millisekunden durchlaufen; Abbruch und
/// Fortschritt meldet dann der Schritt je größter Kante. Ein Suchweg wählt diese Hülle je
/// Kante außerhalb der Schleife, damit der Compiler eine Fassung ohne werfende Aufrufe in
/// der innersten Schleife spezialisiert. Alle übrigen Einhängepunkte reicht sie weiter.
struct WithoutInnerChecks<Base: SearchHooks>: SearchHooks {
    let base: Base

    /// Schleifenlänge, ab der eine Partnerschleife selbst Abbruch und Fortschritt prüft.
    static var span: Int { 1 << 20 }

    @inline(__always) func step(_ offset: Int, of total: Int) throws { try base.step(offset, of: total) }
    @inline(__always) func checkpoint(_ index: Int) throws {}
    @inline(__always) func partner(_ offset: Int, of span: Int) throws {}
    @inline(__always) var countsTriplets: Bool { base.countsTriplets }
    @inline(__always) func reserve(_ row: inout [Side]) { base.reserve(&row) }
    @inline(__always) func finish(count: Int) -> Int? { base.finish(count: count) }
    @inline(__always) func countFilter(_ event: FilterEvent) { base.countFilter(event) }
    @inline(__always) func countFilter(_ event: FilterEvent, times: Int) { base.countFilter(event, times: times) }
    @inline(__always) func countCombinations(_ cause: CombinationCause, _ count: Int) { base.countCombinations(cause, count) }
    @inline(__always) var countsFilterSteps: Bool { base.countsFilterSteps }
}
