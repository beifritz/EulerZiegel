extension AddOns {
    /// Lokaler Melder für ein synchron bearbeitetes Paket. Nur die freigegebenen
    /// Zwischenstände erreichen den gemeinsamen Fortschritt aller Worker.
    final class Progress {
        private let report: (Double) -> Void
        private var mask = 0

        init(report: @escaping (Double) -> Void) {
            self.report = report
        }

        /// Begrenzt die Rückmeldungen auf höchstens 256 je Paket plus Abschluss.
        /// Der erste Schritt bestimmt die kleinste passende Zweierpotenz als Abstand.
        /// - Parameters:
        ///   - offset: Nullbasierte Position, beginnend bei 0.
        ///   - total: Konstante Schrittzahl des Pakets.
        @inline(never) func step(_ offset: Int, of total: Int) {
            if offset == 0 {
                let quotient = (total - 1) / 256
                mask = (1 << (Int.bitWidth - quotient.leadingZeroBitCount)) - 1
            }
            if offset & mask == 0 {
                report(Double(offset) / Double(total))
            }
        }

        /// Auch leere und kurze Pakete melden ihren Abschluss.
        func finish() {
            report(1)
        }
    }
}
