/// Alle äußeren Add-ons mit Laufzeitschaltern, zusammengesetzt aus je einem Typ pro Add-on.
///
/// Die Taktprüfungen werden eingebettet; die eigentliche Arbeit liegt in den
/// nicht eingebetteten Methoden der Add-ons, damit sie im Profiler als eigene
/// Frames erscheint. Innerste Schleifen bleiben frei von Laufzeitschaltern;
/// dafür gibt es eigene Hook-Typen wie `FilterCountingHooks`.
struct RuntimeHooks: SearchHooks {
    let cancellation: CancellationAddOn
    let progress: ProgressAddOn
    let tripletCount: TripletCountAddOn
    let sidePairCapacity: SidePairCapacityAddOn

    /// Erstellt Hooks mit einzelnen Schaltern.
    /// - Parameters:
    ///   - cancellation: Prüft innerhalb des Bereichs auf Abbruch.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands.
    ///   - tripletCount: Zählt die Seitenpaare.
    ///   - sidePairCapacity: Reservierte Plätze je neu belegter Zeile.
    init(cancellation: Bool = true, progress: ((Double) -> Void)? = nil, tripletCount: Bool = true, sidePairCapacity: Int = 0) {
        self.cancellation = CancellationAddOn(isOn: cancellation)
        self.progress = ProgressAddOn(report: progress)
        self.tripletCount = TripletCountAddOn(isOn: tripletCount)
        self.sidePairCapacity = SidePairCapacityAddOn(capacity: sidePairCapacity)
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
        try cancellation.check()
        progress.step(offset, of: total)
    }

    @inline(__always) func checkpoint(_ index: Int) throws {
        if index & 255 == 0 { try cancellation.check() }
    }

    var countsTriplets: Bool { tripletCount.isOn }

    @inline(__always) func reserve(_ row: inout [Side]) {
        sidePairCapacity.reserve(&row)
    }

    func finish(pairs: SidePairTable.Rows) throws -> Int? {
        finish(count: try tripletCount.count(pairs, cancellation: cancellation))
    }

    func finish(count: Int) -> Int? {
        progress.finish()
        return tripletCount.result(count)
    }

    /// Die Filterstatistik liegt in `FilterCountingHooks`; hier entfällt jede Prüfung.
    @inline(__always) func countFilter(_ event: FilterEvent) {}
    @inline(__always) func countFilter(_ event: FilterEvent, times: Int) {}
    @inline(__always) var filterStatistics: BrickSearchFilterStatistics? { nil }
    @inline(__always) var countsFilterSteps: Bool { false }
}
