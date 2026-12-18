extension AddOns {
    /// Reserviert Plätze in neu belegten Seitenpaarzeilen.
    struct SidePairCapacity: SidePairReservation {
        /// Reservierte Plätze je neu belegter Zeile; 0 deaktiviert die Reservierung.
        let capacity: Int

        /// Reserviert Platz, sofern eingeschaltet und die Zeile noch leer ist.
        /// - Parameter row: Partnerzeile der größten Kante.
        @inline(__always) func reserve(_ row: inout [Side]) {
            if capacity > 0 && row.isEmpty { reserveRow(&row) }
        }

        /// Nur belegte Zeilen erhalten Platz; nicht eingebettet, damit die
        /// Reservierung im Profiler als eigener Frame erscheint.
        @inline(never) private func reserveRow(_ row: inout [Side]) {
            row.reserveCapacity(capacity)
        }
    }
}
