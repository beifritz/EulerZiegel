extension AddOns {
    /// Zählt die Tripel bzw. Seitenpaare eines Bereichs.
    struct TripletCount {
        /// Ob gezählt wird.
        let isOn: Bool

        /// Ergebnis für den Bereich.
        /// - Parameter count: Gezählte Tripel.
        /// - Returns: Die Zahl oder nil bei ausgeschalteter Zählung.
        func result(_ count: Int) -> Int? {
            isOn ? count : nil
        }
    }
}
