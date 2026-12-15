/// Einhängepunkte für Add-ons eines Suchwegs.
///
/// Ein Suchweg ist generisch über seine Hooks und wird je Variante getrennt
/// spezialisiert: `NoHooks` ergibt die Grundfunktion ohne Zusatzarbeit,
/// `RuntimeHooks` bündelt alle äußeren Add-ons mit Laufzeitschaltern
/// (je Add-on ein Typ unter `AddOns/`). Add-ons dürfen
/// Ergebnisse nicht verändern; sie beobachten, steuern den Abbruch oder
/// reservieren Speicher.
protocol SearchHooks {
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

    /// Ob ein Suchweg mit eigener Zählung Tripel zählen soll.
    var countsTriplets: Bool { get }

    /// Bereitet eine Partnerzeile vor dem Eintragen vor.
    /// - Parameter row: Partnerzeile der größten Kante.
    func reserve(_ row: inout [Side])

    /// Schließt einen SidePairs-Bereich ab.
    /// - Parameter pairs: Partnerlisten des Bereichs.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt.
    /// - Throws: `CancellationError` bei Task-Abbruch während der Zählung.
    func finish(pairs: SidePairTable.Rows) throws -> Int?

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

    /// Gesammelte Filterstatistik, sofern eingeschaltet.
    var filterStatistics: BrickSearchFilterStatistics? { get }

    /// Ob die Filterstatistik zählt. Nachträgliche Zählungen über ganze Tabellen fragen dies
    /// vorher ab, weil der Compiler solche Schleifen trotz leerem `countFilter` nicht streicht.
    var countsFilterSteps: Bool { get }
}

/// Beobachtbare Schritte der Filterstatistik.
enum FilterEvent: Int, CaseIterable {
    case candidate, parityRejected, residueRejected, squareCheck, hit
    case scale, unusableScale, mask, rejectedMask, partner, largerPartner, rejectedPartner, pairCheck, pairHit
    case primitiveSkippedEdge, primitiveSkippedPair, primitiveSavedPairCheck, nonPrimitiveHit
}

/// Grundfunktion ohne Add-ons; alle Einhängepunkte entfallen nach dem Einbetten.
struct NoHooks: SearchHooks {
    @inline(__always) func step(_ offset: Int, of total: Int) throws {}
    @inline(__always) func checkpoint(_ index: Int) throws {}
    @inline(__always) var countsTriplets: Bool { false }
    @inline(__always) func reserve(_ row: inout [Side]) {}
    @inline(__always) func finish(pairs: SidePairTable.Rows) throws -> Int? { nil }
    @inline(__always) func finish(count: Int) -> Int? { nil }
    @inline(__always) func countFilter(_ event: FilterEvent) {}
    @inline(__always) func countFilter(_ event: FilterEvent, times: Int) {}
    @inline(__always) var filterStatistics: BrickSearchFilterStatistics? { nil }
    @inline(__always) var countsFilterSteps: Bool { false }
}
