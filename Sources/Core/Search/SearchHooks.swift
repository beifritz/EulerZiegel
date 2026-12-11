/// Einhängepunkte für Add-ons eines Suchwegs.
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
    func finish(pairs: SidePairCollector.SidePairs) throws -> Int?

    /// Schließt einen Bereich mit selbst gezählten Tripeln ab.
    /// - Parameter count: Gezählte Tripel; ohne `countsTriplets` bedeutungslos.
    /// - Returns: Anzahl der Tripel, sofern gezählt.
    func finish(count: Int) -> Int?

    /// Zählt einen Schritt der Brute-Force-Filter; nur beobachtend.
    /// - Parameter event: Art des Schritts.
    mutating func countFilter(_ event: FilterEvent)

    /// Gesammelte Filterstatistik, sofern eingeschaltet.
    var filterStatistics: BrickSearchFilterStatistics? { get }
}

/// Beobachtbare Schritte der Brute-Force-Filter.
enum FilterEvent {
    case candidate, parityRejected, residueRejected, squareCheck, hit
}

/// Grundfunktion ohne Add-ons; alle Einhängepunkte entfallen nach dem Einbetten.
struct NoHooks: SearchHooks {
    @inline(__always) func step(_ offset: Int, of total: Int) throws {}
    @inline(__always) func checkpoint(_ index: Int) throws {}
    @inline(__always) var countsTriplets: Bool { false }
    @inline(__always) func reserve(_ row: inout [Side]) {}
    @inline(__always) func finish(pairs: SidePairCollector.SidePairs) throws -> Int? { nil }
    @inline(__always) func finish(count: Int) -> Int? { nil }
    @inline(__always) mutating func countFilter(_ event: FilterEvent) {}
    @inline(__always) var filterStatistics: BrickSearchFilterStatistics? { nil }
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
    /// Zählt die Arbeit der Brute-Force-Filter.
    let countsFilters: Bool
    /// Bisher gezählte Filterschritte des Bereichs.
    private var statistics = BrickSearchFilterStatistics()

    /// Erstellt Hooks mit einzelnen Schaltern.
    /// - Parameters:
    ///   - cancellation: Prüft innerhalb des Bereichs auf Abbruch.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands.
    ///   - tripletCount: Zählt die Seitenpaare.
    ///   - sidePairCapacity: Reservierte Plätze je neu belegter Zeile.
    ///   - filterStatistics: Zählt die Arbeit der Brute-Force-Filter.
    init(cancellation: Bool = true, progress: ((Double) -> Void)? = nil, tripletCount: Bool = true, sidePairCapacity: Int = 0, filterStatistics: Bool = false) {
        self.cancellation = cancellation
        self.progress = progress
        self.tripletCount = tripletCount
        self.sidePairCapacity = sidePairCapacity
        self.countsFilters = filterStatistics
    }

    /// Erstellt Hooks aus den öffentlichen Add-on-Einstellungen für einen Bereich.
    /// - Parameters:
    ///   - addOns: Eingeschaltete Add-on-Einstellungen.
    ///   - range: Bereich, auf den sich der Fortschritt bezieht.
    init(_ addOns: BrickSearchAddOns, range: ClosedRange<Edge>) {
        self.init(cancellation: addOns.cancellation,
                  progress: addOns.progress.map { progress in { progress.update(range: range, fraction: $0) } },
                  tripletCount: addOns.tripletCount,
                  sidePairCapacity: addOns.sidePairCapacity,
                  filterStatistics: addOns.filterStatistics)
    }

    @inline(__always) func step(_ offset: Int, of total: Int) throws {
        guard offset & 255 == 0 else { return }
        if cancellation { try checkCancellation() }
        if progress != nil { reportProgress(Double(offset) / Double(total)) }
    }

    @inline(__always) func checkpoint(_ index: Int) throws {
        if cancellation && index & 255 == 0 { try checkCancellation() }
    }

    var countsTriplets: Bool { tripletCount }

    @inline(__always) func reserve(_ row: inout [Side]) {
        if sidePairCapacity > 0 && row.isEmpty { reserveRow(&row) }
    }

    func finish(pairs: SidePairCollector.SidePairs) throws -> Int? {
        finish(count: tripletCount ? try countTriplets(pairs) : 0)
    }

    func finish(count: Int) -> Int? {
        if progress != nil { reportProgress(1) }
        return tripletCount ? count : nil
    }

    @inline(__always) mutating func countFilter(_ event: FilterEvent) {
        if countsFilters { record(event) }
    }

    var filterStatistics: BrickSearchFilterStatistics? { countsFilters ? statistics : nil }

    @inline(never) private mutating func record(_ event: FilterEvent) {
        switch event {
        case .candidate: statistics.candidates += 1
        case .parityRejected: statistics.parityRejected += 1
        case .residueRejected: statistics.residueRejected += 1
        case .squareCheck: statistics.squareChecks += 1
        case .hit: statistics.hits += 1
        }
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
