extension EulerCore {
    /// Einzelnes Add-on eines Suchlaufs.
    public enum AddOn: String, CaseIterable, Sendable {
        /// Abbruchprüfung innerhalb eines Bereichs.
        case cancellation
        /// Arbeitsstand je Bereich.
        case progress
        /// Signpost-Intervalle für Instruments.
        case signposts
        /// Tripel- bzw. Seitenpaarzahl.
        case tripletCount
        /// Reservierte Plätze je Seitenpaarzeile.
        case sidePairCapacity
        /// Zählwerte der Brute-Force-Filter.
        case filterStatistics

        /// Ob das Add-on für alle Suchwege gilt.
        public var isGeneral: Bool {
            switch self {
            case .cancellation, .progress, .signposts: true
            case .tripletCount, .sidePairCapacity, .filterStatistics: false
            }
        }
    }
}

extension EulerCore {
    /// Eine Optionsachse eines Suchwegs, z. B. `parity` mit den Werten `off` und `on`.
    ///
    /// Optionen gehören zum Suchvertrag: Sie bestimmen, wie Kandidaten erzeugt oder
    /// vorgeprüft werden, verändern aber nie die gefundenen Ziegel.
    public struct OptionAxis: Sendable, Hashable, Identifiable {
        /// Schlüssel in Profil, CLI (`--option key=value`) und Suchvertrag.
        public let key: String
        /// Zulässige Werte in fester Reihenfolge.
        public let values: [String]
        /// Wert, wenn die Option nicht gewählt ist.
        public let defaultValue: String
        /// Kurze Beschreibung für Hilfe und GUI.
        public let summary: String

        /// Eindeutige Kennung für `Identifiable`; gleich dem Achsenschlüssel.
        public var id: String { key }

        init(key: String, values: [String], defaultValue: String, summary: String) {
            precondition(values.contains(defaultValue), "Standardwert muss zulässig sein")
            self.key = key
            self.values = values
            self.defaultValue = defaultValue
            self.summary = summary
        }
    }
}

extension EulerCore {
    /// Gewählte Optionswerte je Achse; fehlende Achsen nehmen ihren Standard.
    public struct Options: Sendable, Hashable, Codable, ExpressibleByDictionaryLiteral {
        /// Wert je Achsenschlüssel.
        public var values: [String: String]

        /// Erstellt eine Auswahl.
        /// - Parameter values: Wert je Achsenschlüssel.
        public init(_ values: [String: String] = [:]) {
            self.values = values
        }

        /// Erstellt eine Auswahl aus einem Wörterbuchliteral, z. B. `["parity": "on"]`.
        /// - Parameter elements: Paare aus Achsenschlüssel und Wert; bei doppelten Schlüsseln gilt der letzte.
        public init(dictionaryLiteral elements: (String, String)...) {
            self.init(Dictionary(elements, uniquingKeysWith: { $1 }))
        }

        public init(from decoder: any Decoder) throws {
            values = try decoder.singleValueContainer().decode([String: String].self)
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(values)
        }

        /// Wert einer Achse.
        public subscript(key: String) -> String? {
            get { values[key] }
            set { values[key] = newValue }
        }
    }
}

extension EulerCore {
    /// Beschreibung eines Suchwegs: Verfahren, Ausführungsart, Optionen und Add-ons.
    ///
    /// Einzige Quelle für Prüfung, CLI, GUI und Profil. Die Beschreibungen entstehen
    /// aus den internen Suchweg-Typen und ihren Fähigkeitsprotokollen.
    public struct Path: Sendable, Hashable, Identifiable {
        /// Mathematisches Verfahren.
        public let algorithm: EulerCore.Algorithm
        /// Ausführungsart.
        public let mode: EulerCore.Mode
        /// Kurzbeschreibung für Hilfe und GUI.
        public let summary: String
        /// Optionsachsen in fester Reihenfolge.
        public let options: [EulerCore.OptionAxis]
        /// Geordnete Zählergruppen, leer bei Suchwegen ohne Filterstatistik.
        public let filterGroups: [EulerCore.FilterGroup]
        /// Wirksame Add-ons.
        public let addOns: Set<EulerCore.AddOn>
        /// Ob der Suchweg nur primitive Ziegel erzeugt (Schnellpfad); sonst werden die
        /// Treffer der vollen Suche gefiltert.
        public let searchesPrimitiveBricks: Bool
        /// Ob dies der bevorzugte (schnellste) Weg seines Verfahrens ist; genau einer je Verfahren.
        public let isPreferred: Bool
        /// Optionen, unter denen der Weg als unabhängige Referenz gilt; nil, wenn er nie Referenz ist.
        public let referenceOptions: EulerCore.Options?
        /// Ob `EulerCore.CombinationFates` das Schicksal jeder Kantenkombination berechnen kann.
        public let classifiesCombinations: Bool
        /// Name der Vorbereitungsphase für Fortschrittsanzeigen, z. B. „Tripelgraph erzeugen“.
        public let preparationPhase: String
        /// Name der Suchphase für Fortschrittsanzeigen, z. B. „Skalieren und Suchen“.
        public let searchPhase: String

        /// Stabile Kennung, z. B. `gaussian/direct`.
        public var id: String { "\(algorithm.rawValue)/\(mode.rawValue)" }

        /// Alle Suchwege in fester Reihenfolge.
        public static var all: [EulerCore.Path] { SearchPaths.all.map { $0.descriptor } }

        /// Sucht den Suchweg zu Verfahren und Ausführungsart.
        /// - Parameters:
        ///   - algorithm: Verfahren.
        ///   - mode: Ausführungsart.
        /// - Returns: Beschreibung oder nil, wenn die Kombination keinen Suchweg hat.
        public static func find(algorithm: EulerCore.Algorithm, mode: EulerCore.Mode) -> EulerCore.Path? {
            SearchPaths.type(algorithm: algorithm, mode: mode)?.descriptor
        }

        /// Achse zu einem Schlüssel.
        /// - Parameter key: Achsenschlüssel.
        /// - Returns: Achse oder nil.
        public func axis(_ key: String) -> EulerCore.OptionAxis? {
            options.first { $0.key == key }
        }

        /// Ergänzt fehlende Achsen um ihre Standards und prüft die Auswahl.
        /// - Parameter selection: Gewählte Werte.
        /// - Returns: Vollständige Auswahl mit genau einem Wert je Achse.
        /// - Throws: `EulerCore.Error.unknownOption` oder `.invalidOptionValue`.
        public func resolve(_ selection: EulerCore.Options) throws -> EulerCore.Options {
            for (key, value) in selection.values {
                guard let axis = axis(key) else { throw EulerCore.Error.unknownOption(key: key, path: id) }
                guard axis.values.contains(value) else { throw EulerCore.Error.invalidOptionValue(key: key, value: value, allowed: axis.values) }
            }
            var resolved = EulerCore.Options()
            for axis in options { resolved[axis.key] = selection[axis.key] ?? axis.defaultValue }
            return resolved
        }

        /// Ob eine Prüfung mit diesen Optionen als unabhängige Referenz gilt.
        ///
        /// Beide Auswahlen werden vor dem Vergleich um ihre Standards ergänzt.
        /// - Parameter options: Gewählte Optionen, z. B. aus einem gespeicherten Lauf.
        /// - Returns: true nur für einen Referenzweg mit seinen Referenzoptionen; ungültige Optionen ergeben false.
        public func isReference(options: EulerCore.Options) -> Bool {
            guard let referenceOptions, let resolved = try? resolve(options) else { return false }
            return resolved == (try? resolve(referenceOptions))
        }
    }
}

extension EulerCore.Configuration {
    /// Beschreibung des gewählten Suchwegs; eine geprüfte Konfiguration hat stets einen.
    public var path: EulerCore.Path {
        guard let path = EulerCore.Path.find(algorithm: algorithm, mode: mode) else {
            preconditionFailure("Geprüfte Konfiguration ohne Suchweg")
        }
        return path
    }
}

extension EulerCore.AddOns {
    /// Eingeschaltete Add-ons, die beim gewählten Suchweg keine Wirkung haben.
    /// - Parameter configuration: Geprüfte Suchkonfiguration.
    /// - Returns: Wirkungslose Add-ons in fester Reihenfolge; leer bei ausgeschaltetem Hauptschalter.
    public func ineffective(for configuration: EulerCore.Configuration) -> [EulerCore.AddOn] {
        guard enabled else { return [] }
        return EulerCore.AddOn.allCases.filter { isSwitchedOn($0) && !configuration.path.addOns.contains($0) }
    }

    /// Ob ein einzelnes Add-on eingeschaltet ist, unabhängig vom Hauptschalter.
    ///
    /// Der vollständige `switch` erzwingt beim Kompilieren einen Fall für jedes neue Add-on.
    /// - Parameter addOn: Add-on.
    /// - Returns: Schalterwert, Fortschrittsobjekt vorhanden bzw. Reservierung größer 0.
    func isSwitchedOn(_ addOn: EulerCore.AddOn) -> Bool {
        switch addOn {
        case .cancellation: cancellation
        case .progress: progress != nil
        case .signposts: signposts
        case .tripletCount: tripletCount
        case .sidePairCapacity: sidePairCapacity > 0
        case .filterStatistics: filterStatistics
        }
    }
}
