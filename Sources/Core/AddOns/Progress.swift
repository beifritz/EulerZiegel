extension AddOns {
    /// Lokaler Melder für ein synchron bearbeitetes Paket. Nur die freigegebenen
    /// Zwischenstände erreichen den gemeinsamen Fortschritt aller Worker.
    final class Progress {
        private let report: (Double) -> Void
        private var mask = 0
        private var outerOffset = 0
        private var outerCount = 0
        private var nextPartner = 0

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
            if total <= 16 {
                outerOffset = offset
                outerCount = total
                nextPartner = 1
            }
            if offset & mask == 0 {
                report(Double(offset) / Double(total))
            }
        }

        /// Teilt das Meldebudget gleichmäßig auf die äußeren Schritte auf.
        /// Die erste Meldung je Kante übernimmt step. Offset und Spanne sind
        /// Kantendifferenzen, auch bei einer Schrittweite von zwei.
        @inline(never) func partner(_ offset: Int, of span: Int) {
            guard outerCount > 0, offset >= nextPartner, offset < span else { return }
            let slots = 256 / outerCount
            let interval = (span - 1) / slots + 1
            guard offset >= interval else {
                nextPartner = interval
                return
            }
            nextPartner = offset + interval
            report((Double(outerOffset) + Double(offset) / Double(span)) / Double(outerCount))
        }

        /// Auch leere und kurze Pakete melden ihren Abschluss.
        func finish() {
            report(1)
        }
    }
}
