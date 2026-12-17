extension BrickSearch {
    /// Zusammengehörige Filterzähler eines Suchwegs in Ausgabereihenfolge.
    public struct FilterGroup: Hashable, Sendable {
        /// Bezeichnung der Gruppe, sofern sie eine eigene Überschrift hat.
        public let title: String?
        /// Rohwerte und Bezugsgrößen der Gruppe.
        public let counters: [Counter]

        /// Bedeutung eines Rohwerts der Filterstatistik.
        public struct Counter: Hashable, Sendable {
            /// Zugriff auf einen ganzzahligen Rohwert.
            public typealias Field = KeyPath<BrickSearch.FilterStatistics, Int> & Sendable

            /// Bezeichnung des Zählers in diesem Suchweg.
            public let label: String
            /// Zugehöriger Rohwert.
            public let field: Field
            /// Die Summe dieser Felder ist die Bezugsgröße für einen Anteil. Leer ohne Anteil.
            public let shareOf: [Field]
            /// Ob der Zähler auch den laufenden Fortschritt beschreibt.
            public let showsProgress: Bool

            init(_ label: String, _ field: Field, shareOf: [Field] = [], progress: Bool = false) {
                self.label = label
                self.field = field
                self.shareOf = shareOf
                self.showsProgress = progress
            }
        }
    }
}
