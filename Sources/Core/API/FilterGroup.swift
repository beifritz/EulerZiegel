import Foundation

extension EulerCore {
    /// Zusammengehörige Filterzähler eines Suchwegs in Ausgabereihenfolge.
    public struct FilterGroup: Hashable, Sendable {
        /// Bezeichnung der Gruppe, sofern sie eine eigene Überschrift hat.
        public let title: String?
        /// Rohwerte und Bezugsgrößen der Gruppe.
        public let counters: [Counter]

        init(title: String.LocalizationValue?, counters: [Counter]) {
            self.title = title.map { String(localized: $0, bundle: #bundle) }
            self.counters = counters
        }

        /// Bedeutung eines Rohwerts der Filterstatistik.
        public struct Counter: Hashable, Sendable {
            /// Zugriff auf einen ganzzahligen Rohwert.
            public typealias Field = KeyPath<EulerCore.FilterStatistics, Int> & Sendable

            /// Bezeichnung des Zählers in diesem Suchweg.
            public let label: String
            /// Zugehöriger Rohwert.
            public let field: Field
            /// Die Summe dieser Felder ist die Bezugsgröße für einen Anteil. Leer ohne Anteil.
            public let shareOf: [Field]
            /// Ob der Zähler auch den laufenden Fortschritt beschreibt.
            public let showsProgress: Bool

            init(_ label: String.LocalizationValue, _ field: Field, shareOf: [Field] = [], progress: Bool = false) {
                self.label = String(localized: label, bundle: #bundle)
                self.field = field
                self.shareOf = shareOf
                self.showsProgress = progress
            }
        }
    }
}
