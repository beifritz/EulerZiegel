/// Namensraum der internen Add-on-Typen (`AddOns.Cancellation`, `AddOns.Progress`, …).
///
/// Die öffentlichen Schalter stehen in `EulerCore.AddOns`; innerhalb von `EulerCore` meint
/// `AddOns` daher diesen öffentlichen Typ.
enum AddOns {}

extension AddOns {
    /// Alle äußeren Add-ons mit Laufzeitschaltern, zusammengesetzt aus je einem Typ pro Add-on.
    ///
    /// Die Taktprüfungen werden eingebettet; die eigentliche Arbeit liegt in den
    /// nicht eingebetteten Methoden der Add-ons, damit sie im Profiler als eigene
    /// Frames erscheint. Innerste Schleifen bleiben frei von Laufzeitschaltern;
    /// dafür gibt es eigene Hook-Typen wie `AddOns.FilterCountingHooks`.
    struct RuntimeHooks: SearchHooks {
        let cancellation: AddOns.Cancellation
        let progress: AddOns.Progress?
        let tripletCount: AddOns.TripletCount
        let sidePairCapacity: AddOns.SidePairCapacity

        /// Erstellt Hooks mit einzelnen Schaltern.
        /// - Parameters:
        ///   - cancellation: Prüft innerhalb des Bereichs auf Abbruch.
        ///   - progress: Optionale Rückmeldung des Arbeitsstands.
        ///   - tripletCount: Zählt die Seitenpaare.
        ///   - sidePairCapacity: Reservierte Plätze je neu belegter Zeile.
        init(cancellation: Bool = true, progress: ((Double) -> Void)? = nil, tripletCount: Bool = true, sidePairCapacity: Int = 0) {
            self.cancellation = AddOns.Cancellation(isOn: cancellation)
            self.progress = progress.map(AddOns.Progress.init)
            self.tripletCount = AddOns.TripletCount(isOn: tripletCount)
            self.sidePairCapacity = AddOns.SidePairCapacity(capacity: sidePairCapacity)
        }

        /// Erstellt Hooks aus den öffentlichen Add-on-Einstellungen für einen Bereich.
        /// - Parameters:
        ///   - addOns: Eingeschaltete Add-on-Einstellungen.
        ///   - range: Bereich, auf den sich der Fortschritt bezieht.
        init(_ addOns: EulerCore.AddOns, range: ClosedRange<Edge>) {
            self.init(cancellation: addOns.cancellation,
                      progress: addOns.progress.map { progress in { progress.update(range: range, fraction: $0) } },
                      tripletCount: addOns.tripletCount,
                      sidePairCapacity: addOns.sidePairCapacity)
        }

        @inline(__always) func step(_ offset: Int, of total: Int) throws {
            // Ab 32.769 Schritten ist der Meldeabstand immer ein Vielfaches von 256.
            if offset & 255 == 0 {
                try cancellation.check()
            } else if total > 32_768 {
                return
            }
            progress?.step(offset, of: total)
        }

        @inline(__always) func partner(_ offset: Int, of span: Int) throws {
            guard offset & 255 == 0 else { return }
            try cancellation.check()
            progress?.partner(offset, of: span)
        }

        @inline(__always) func checkpoint(_ index: Int) throws {
            if index & 255 == 0 { try cancellation.check() }
        }

        var countsTriplets: Bool { tripletCount.isOn }

        @inline(__always) func reserve(_ row: inout [Side]) {
            sidePairCapacity.reserve(&row)
        }

        func finish(count: Int) -> Int? {
            progress?.finish()
            return tripletCount.result(count)
        }

        /// Die Filterstatistik liegt in `AddOns.FilterCountingHooks`; hier entfällt jede Prüfung.
        @inline(__always) func countFilter(_ event: FilterEvent) {}
        @inline(__always) func countFilter(_ event: FilterEvent, times: Int) {}
        @inline(__always) func countCombinations(_ cause: CombinationCause, _ count: Int) {}
        @inline(__always) var countsFilterSteps: Bool { false }
    }
}
