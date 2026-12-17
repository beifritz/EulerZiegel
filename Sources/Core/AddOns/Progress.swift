extension AddOns {
    /// Rückmeldung des Arbeitsstands innerhalb eines Bereichs.
    struct Progress {
        /// Empfänger des Anteils `0…1`; nil schaltet das Add-on ab.
        let report: ((Double) -> Void)?

        /// Meldet einen Zwischenstand, sofern eingeschaltet; den Takt wählt der Aufrufer.
        /// - Parameters:
        ///   - offset: Nullbasierte Position im Bereich.
        ///   - total: Anzahl der Schritte im Bereich.
        @inline(__always) func step(_ offset: Int, of total: Int) {
            if report != nil { send(Double(offset) / Double(total)) }
        }

        /// Meldet den Abschluss des Bereichs.
        @inline(__always) func finish() {
            if report != nil { send(1) }
        }

        /// Nicht eingebettet, damit die Meldung im Profiler als eigener Frame erscheint.
        @inline(never) private func send(_ fraction: Double) {
            report?(fraction)
        }
    }
}
