import EulerZiegelCore
import Foundation

/// Gemeinsames Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Suchweg und Suchvertrag; Dateiblock `search`.
    struct Search: Codable, Equatable, Sendable {
        var algorithm = BrickSearchConfiguration.defaultAlgorithm
        var mode = BrickSearchConfiguration.defaultMode
        /// Optionen des Suchwegs, z. B. `{"parity": "on"}`; fehlende Achsen nehmen den Standard.
        var options = BrickSearchOptions()

        init(algorithm: BrickSearchAlgorithm = BrickSearchConfiguration.defaultAlgorithm,
             mode: BrickSearchMode = BrickSearchConfiguration.defaultMode, options: BrickSearchOptions = [:]) {
            self.algorithm = algorithm
            self.mode = mode
            self.options = options
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case algorithm, mode, options }

        /// Liest den Block; `algorithm` und `mode` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `search`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "search")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            algorithm = try values.decode(BrickSearchAlgorithm.self, forKey: .algorithm)
            mode = try values.decode(BrickSearchMode.self, forKey: .mode)
            options = try values.decodeIfPresent(BrickSearchOptions.self, forKey: .options) ?? [:]
        }

        /// Beschreibung des gewählten Suchwegs; nil, wenn er nicht existiert.
        var path: BrickSearchPath? {
            BrickSearchPath.find(algorithm: algorithm, mode: mode)
        }
    }

    /// Ein ausgewählter Bereich größter Kanten, z. B. `{"start": 201, "end": 300}`.
    struct EdgeRange: Codable, Equatable, Sendable, CustomStringConvertible {
        var start: Edge
        var end: Edge

        init(start: Edge, end: Edge) {
            self.start = start
            self.end = end
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case start, end }

        /// Liest einen Bereich; `start` und `end` sind Pflicht.
        /// - Parameter decoder: Decoder eines Eintrags in `run.ranges`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "run.ranges")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            start = try values.decode(Edge.self, forKey: .start)
            end = try values.decode(Edge.self, forKey: .end)
        }

        /// Textform wie bei `--ranges`, z. B. `201-300`.
        var description: String { "\(start)-\(end)" }

        /// Liest eine Bereichsliste wie `201-300,801-1000`; ein einzelner Wert `500` steht für `500-500`.
        /// - Parameter text: Durch Komma getrennte Bereiche.
        /// - Returns: Bereiche in der angegebenen Reihenfolge; Grenzen prüft der Core.
        /// - Throws: ProfileError bei unlesbaren Einträgen.
        static func list(_ text: String) throws -> [EdgeRange] {
            try text.split(separator: ",", omittingEmptySubsequences: false).map { item in
                let bounds = item.trimmingCharacters(in: .whitespaces).split(separator: "-", omittingEmptySubsequences: false)
                guard (1...2).contains(bounds.count), let start = Edge(bounds[0]), let end = Edge(bounds[bounds.count - 1]) else {
                    throw ProfileError(message: "Ungültiger Bereich '\(item)'; erwartet z. B. 201-300,801-1000.")
                }
                return EdgeRange(start: start, end: end)
            }
        }
    }

    /// Suchbereich, Bereichsauswahl und Parallelisierung; Dateiblock `run`.
    struct Run: Codable, Equatable, Sendable {
        var start: Edge = 1
        var end: Edge = 1_000
        var workers = BrickSearchConfiguration.defaultWorkers
        var rangeSize = BrickSearchConfiguration.defaultRangeSize
        /// Ausgewählte Bereiche größter Kanten innerhalb von `start...end`; nil sucht alles.
        var ranges: [EdgeRange]?

        init(start: Edge = 1, end: Edge = 1_000,
             workers: Int = BrickSearchConfiguration.defaultWorkers, rangeSize: Int = BrickSearchConfiguration.defaultRangeSize) {
            self.start = start
            self.end = end
            self.workers = workers
            self.rangeSize = rangeSize
        }

        enum CodingKeys: String, CodingKey, CaseIterable { case start, end, workers, rangeSize, ranges }

        /// Liest den Block; `start` und `end` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `run`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "run")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            start = try values.decode(Edge.self, forKey: .start)
            end = try values.decode(Edge.self, forKey: .end)
            // `contains` + `decode`: ein explizites null ist ungültig statt Default.
            workers = try values.contains(.workers) ? values.decode(Int.self, forKey: .workers) : BrickSearchConfiguration.defaultWorkers
            rangeSize = try values.contains(.rangeSize) ? values.decode(Int.self, forKey: .rangeSize) : BrickSearchConfiguration.defaultRangeSize
            ranges = try values.decodeIfPresent([EdgeRange].self, forKey: .ranges)
        }

        /// Ausgewählte Bereiche für Anzeigen, z. B. `201...300, 801...1.000`; nil ohne Auswahl.
        var selectionText: String? {
            ranges.map { $0.map { "\($0.start.formatted(.number))...\($0.end.formatted(.number))" }.joined(separator: ", ") }
        }
    }

    /// Add-on-Einstellungen; Dateiblock `addOns` mit allgemeinen und wegabhängigen Add-ons.
    struct AddOns: Codable, Equatable, Sendable {
        /// Add-ons aller Suchwege; Block `general`.
        struct General: Codable, Equatable, Sendable {
            /// Abbruchprüfung innerhalb eines Bereichs.
            var cancellation = true
            var progress = true
            /// Markiert Vorbereitung und Bereiche für Instruments; standardmäßig aus.
            var signposts = false

            init() {}

            enum CodingKeys: String, CodingKey, CaseIterable { case cancellation, progress, signposts }

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `general`.
            /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
            init(from decoder: any Decoder) throws {
                try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns.general")
                let values = try decoder.container(keyedBy: CodingKeys.self)
                cancellation = try values.decodeIfPresent(Bool.self, forKey: .cancellation) ?? true
                progress = try values.decodeIfPresent(Bool.self, forKey: .progress) ?? true
                signposts = try values.decodeIfPresent(Bool.self, forKey: .signposts) ?? false
            }
        }

        /// Add-ons, die nur bestimmte Suchwege nutzen; Block `path`.
        /// Welche Suchwege sie unterstützen, beschreibt `BrickSearchPath.addOns`.
        struct Path: Codable, Equatable, Sendable {
            /// Tripel- bzw. Seitenpaarzählung.
            var tripletCount = true
            /// Reservierte Plätze je neu belegter Seitenpaarzeile.
            var sidePairCapacity = 4
            /// Filterstatistik; standardmäßig aus.
            var filterStatistics = false

            init() {}

            enum CodingKeys: String, CodingKey, CaseIterable { case tripletCount, sidePairCapacity, filterStatistics }

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `path`.
            /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
            init(from decoder: any Decoder) throws {
                try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns.path")
                let values = try decoder.container(keyedBy: CodingKeys.self)
                tripletCount = try values.decodeIfPresent(Bool.self, forKey: .tripletCount) ?? true
                sidePairCapacity = try values.decodeIfPresent(Int.self, forKey: .sidePairCapacity) ?? 4
                filterStatistics = try values.decodeIfPresent(Bool.self, forKey: .filterStatistics) ?? false
            }
        }

        /// Übergeordneter Schalter; aus läuft die Grundfunktion.
        var enabled = true
        var general = General()
        var path = Path()

        /// Erstellt die Standardeinstellungen.
        init() {}

        enum CodingKeys: String, CodingKey, CaseIterable { case enabled, general, path }

        /// Liest den Block mit Defaults für fehlende Felder.
        /// - Parameter decoder: Decoder des Blocks `addOns`.
        /// - Throws: DecodingError bei ungültigen Werten; ProfileError bei unbekannten Feldern.
        init(from decoder: any Decoder) throws {
            try decoder.rejectUnknownKeys(CodingKeys.self, block: "addOns")
            let values = try decoder.container(keyedBy: CodingKeys.self)
            enabled = try values.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
            general = try values.decodeIfPresent(General.self, forKey: .general) ?? General()
            path = try values.decodeIfPresent(Path.self, forKey: .path) ?? Path()
        }
    }

    var name = "Standard"
    var note = ""
    var search = Search()
    var run = Run()
    var addOns = AddOns()

    enum CodingKeys: String, CodingKey, CaseIterable { case name, note, search, run, addOns }

    /// Erstellt ein Profil aus Einzelwerten; fehlende Werte erhalten die Standards.
    init(name: String = "Standard", note: String = "", start: Edge = 1, end: Edge = 1_000,
         algorithm: BrickSearchAlgorithm = BrickSearchConfiguration.defaultAlgorithm,
         mode: BrickSearchMode = BrickSearchConfiguration.defaultMode,
         workers: Int = BrickSearchConfiguration.defaultWorkers, rangeSize: Int = BrickSearchConfiguration.defaultRangeSize,
         options: BrickSearchOptions = [:], addOns: AddOns = AddOns()) {
        self.name = name
        self.note = note
        self.search = Search(algorithm: algorithm, mode: mode, options: options)
        self.run = Run(start: start, end: end, workers: workers, rangeSize: rangeSize)
        self.addOns = addOns
    }

    /// Übersetzt die Add-on-Einstellungen für den Core; einzige Stelle für CLI und GUI.
    /// - Parameters:
    ///   - progress: Fortschrittsobjekt, sofern Fortschritt erfasst wird.
    ///   - forceCancellation: Erzwingt die Abbruchprüfung, z. B. für die GUI.
    /// - Returns: Add-on-Einstellungen des Core.
    func coreAddOns(progress: BrickSearchProgress? = nil, forceCancellation: Bool = false) -> BrickSearchAddOns {
        BrickSearchAddOns(enabled: addOns.enabled, cancellation: forceCancellation || addOns.general.cancellation,
                          progress: progress, tripletCount: addOns.path.tripletCount,
                          sidePairCapacity: addOns.path.sidePairCapacity,
                          filterStatistics: addOns.path.filterStatistics, signposts: addOns.general.signposts)
    }

    /// Ob Fortschritt erfasst werden soll.
    var collectsProgress: Bool { addOns.enabled && addOns.general.progress }

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> BrickSearchConfiguration {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        guard addOns.path.sidePairCapacity >= 0 else {
            throw ProfileError(message: "Die Seitenpaar-Reservierung darf nicht negativ sein.")
        }
        do {
            return try BrickSearchConfiguration(
                from: run.start, to: run.end, algorithm: search.algorithm, mode: search.mode,
                options: search.options, workers: run.workers, rangeSize: run.rangeSize,
                selection: run.ranges?.map { range -> ClosedRange<Edge> in
                    guard range.start <= range.end else { throw BrickSearchError.invalidSelection }
                    return range.start...range.end
                }
            )
        } catch {
            throw ProfileError(message: error.localizedDescription)
        }
    }

    /// Prüft Dateimetadaten und lässt den Core die Suchwerte prüfen.
    /// - Throws: ProfileError bei ungültigem Profil.
    func validate() throws {
        _ = try configuration()
    }
}

extension RunProfile {
    /// Liest das Profilformat mit Blöcken `search`, `run` und `addOns`.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Werten;
    ///   ProfileError bei unbekannten Feldern, z. B. aus früheren Formaten.
    init(from decoder: any Decoder) throws {
        try decoder.rejectUnknownKeys(CodingKeys.self, block: "Profil")
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        note = try values.decodeIfPresent(String.self, forKey: .note) ?? ""
        search = try values.decode(Search.self, forKey: .search)
        run = try values.decode(Run.self, forKey: .run)
        addOns = try values.decodeIfPresent(AddOns.self, forKey: .addOns) ?? AddOns()
    }
}

/// Beliebiger Feldname, um unbekannte Felder eines Blocks zu finden.
private struct AnyCodingKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
}

extension Decoder {
    /// Lehnt Felder ab, die der Block nicht kennt; Tippfehler und frühere Formate fallen so auf.
    /// - Parameters:
    ///   - keys: Bekannte Felder des Blocks.
    ///   - block: Name des Blocks für die Fehlermeldung.
    /// - Throws: ProfileError mit den unbekannten und den erlaubten Feldern.
    func rejectUnknownKeys<Keys: CodingKey & CaseIterable>(_ keys: Keys.Type, block: String) throws {
        let known = keys.allCases.map(\.stringValue)
        let unknown = try container(keyedBy: AnyCodingKey.self).allKeys.map(\.stringValue)
            .filter { !known.contains($0) }.sorted()
        guard unknown.isEmpty else {
            throw ProfileError(message: "Unbekanntes Feld in '\(block)': \(unknown.joined(separator: ", ")); erlaubt: \(known.joined(separator: ", ")).")
        }
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
