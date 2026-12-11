/// Einhängepunkte für Add-ons eines Seitenpaar-Suchwegs.
///
/// Ein Suchweg ist generisch über seine Hooks und wird je Variante getrennt
/// spezialisiert: `NoHooks` ergibt die Grundfunktion ohne Zusatzarbeit,
/// `RuntimeHooks` bündelt alle Add-ons mit Laufzeitschaltern. Add-ons dürfen
/// Ergebnisse nicht verändern; sie beobachten, steuern den Abbruch oder
/// reservieren Speicher.
protocol SearchHooks {
    /// Meldet einen Schleifenschritt; Abbruch und Fortschritt wählen ihren Takt selbst.
    /// - Parameters:
    ///   - offset: Nullbasierte Position im Bereich.
    ///   - total: Anzahl der Schritte im Bereich.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    func step(_ offset: Int, of total: Int) throws

    /// Bereitet eine Partnerzeile vor dem Eintragen vor.
    /// - Parameter row: Partnerzeile der größten Kante.
    func reserve(_ row: inout [Side])

    /// Schließt einen Bereich ab.
    /// - Parameter pairs: Partnerlisten des Bereichs.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt.
    /// - Throws: `CancellationError` bei Task-Abbruch während der Zählung.
    func finish(pairs: SidePairCollector.SidePairs) throws -> Int?
}

/// Grundfunktion ohne Add-ons; alle Einhängepunkte entfallen nach dem Einbetten.
struct NoHooks: SearchHooks {
    @inline(__always) func step(_ offset: Int, of total: Int) throws {}
    @inline(__always) func reserve(_ row: inout [Side]) {}
    @inline(__always) func finish(pairs: SidePairCollector.SidePairs) throws -> Int? { nil }
}

/// Alle Add-ons mit Laufzeitschaltern.
///
/// Die Taktprüfungen werden eingebettet; die eigentliche Arbeit liegt in
/// nicht eingebetteten Methoden, damit sie im Profiler als eigene Frames erscheint.
struct RuntimeHooks: SearchHooks {
    /// Prüft innerhalb des Bereichs auf Task-Abbruch.
    let cancellation: Bool
    /// Rückmeldung des Arbeitsstands im Bereich.
    let progress: ((Double) -> Void)?
    /// Zählt die Seitenpaare des Bereichs.
    let tripletCount: Bool
    /// Reservierte Plätze je neu belegter Zeile; 0 deaktiviert die Reservierung.
    let sidePairCapacity: Int

    /// Erstellt Hooks mit einzelnen Schaltern.
    /// - Parameters:
    ///   - cancellation: Prüft innerhalb des Bereichs auf Abbruch.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands.
    ///   - tripletCount: Zählt die Seitenpaare.
    ///   - sidePairCapacity: Reservierte Plätze je neu belegter Zeile.
    init(cancellation: Bool = true, progress: ((Double) -> Void)? = nil, tripletCount: Bool = true, sidePairCapacity: Int = 0) {
        self.cancellation = cancellation
        self.progress = progress
        self.tripletCount = tripletCount
        self.sidePairCapacity = sidePairCapacity
    }

    /// Erstellt Hooks aus den öffentlichen Add-on-Einstellungen für einen Bereich.
    /// - Parameters:
    ///   - addOns: Eingeschaltete Add-on-Einstellungen.
    ///   - range: Bereich, auf den sich der Fortschritt bezieht.
    init(_ addOns: BrickSearchAddOns, range: ClosedRange<Edge>) {
        self.init(cancellation: addOns.cancellation,
                  progress: addOns.progress.map { progress in { progress.update(range: range, fraction: $0) } },
                  tripletCount: addOns.tripletCount,
                  sidePairCapacity: addOns.sidePairCapacity)
    }

    @inline(__always) func step(_ offset: Int, of total: Int) throws {
        guard offset & 255 == 0 else { return }
        if cancellation { try checkCancellation() }
        if progress != nil { reportProgress(Double(offset) / Double(total)) }
    }

    @inline(__always) func reserve(_ row: inout [Side]) {
        if sidePairCapacity > 0 && row.isEmpty { reserveRow(&row) }
    }

    func finish(pairs: SidePairCollector.SidePairs) throws -> Int? {
        if progress != nil { reportProgress(1) }
        return tripletCount ? try countTriplets(pairs) : nil
    }

    @inline(never) private func checkCancellation() throws {
        try Task.checkCancellation()
    }

    @inline(never) private func reportProgress(_ fraction: Double) {
        progress?(fraction)
    }

    /// Nur belegte Zeilen erhalten Platz für mehrere Partner.
    @inline(never) private func reserveRow(_ row: inout [Side]) {
        row.reserveCapacity(sidePairCapacity)
    }

    @inline(never) private func countTriplets(_ pairs: SidePairCollector.SidePairs) throws -> Int {
        var count = 0
        for (index, partners) in pairs.enumerated() {
            if cancellation && index & 4095 == 0 { try Task.checkCancellation() }
            count += partners.count
        }
        return count
    }
}
