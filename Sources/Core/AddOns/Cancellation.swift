extension AddOns {
    /// Abbruchprüfung innerhalb eines Bereichs; zwischen Bereichen prüft `RangeExecutor` stets.
    struct Cancellation {
        /// Ob innerhalb des Bereichs geprüft wird.
        let isOn: Bool

        /// Prüft auf Task-Abbruch, sofern eingeschaltet; den Takt wählt der Aufrufer.
        /// - Throws: `CancellationError` bei Task-Abbruch.
        @inline(__always) func check() throws {
            if isOn { try checkCancellation() }
        }

        /// Nicht eingebettet, damit die Prüfung im Profiler als eigener Frame erscheint.
        @inline(never) private func checkCancellation() throws {
            try Task.checkCancellation()
        }
    }
}
