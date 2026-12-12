import EulerZiegelCore
import Foundation

/// Gemeinsames Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Dateidarstellung der unabhängig kombinierbaren Brute-Force-Filter.
    enum Filters: String, Codable, Sendable {
        case none
        case parity
        case residues
        case parityAndResidues = "parity,residues"

        var coreFilters: BrickSearchFilters {
            switch self {
            case .none: []
            case .parity: .parity
            case .residues: .residues
            case .parityAndResidues: [.parity, .residues]
            }
        }
    }

    /// Suchweg und Suchvertrag; Dateiblock `search`.
    struct Search: Codable, Equatable, Sendable {
        var algorithm = BrickSearchConfiguration.defaultAlgorithm
        var mode = BrickSearchConfiguration.defaultMode
        /// Nur bei Brute Force; andere Suchwege verlangen `none`.
        var filters: Filters = .none

        init(algorithm: BrickSearchAlgorithm = BrickSearchConfiguration.defaultAlgorithm,
             mode: BrickSearchMode = BrickSearchConfiguration.defaultMode, filters: Filters = .none) {
            self.algorithm = algorithm
            self.mode = mode
            self.filters = filters
        }

        /// Liest den Block; `algorithm` und `mode` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `search`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten.
        init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            algorithm = try values.decode(BrickSearchAlgorithm.self, forKey: .algorithm)
            mode = try values.decode(BrickSearchMode.self, forKey: .mode)
            filters = try values.contains(.filters) ? values.decode(Filters.self, forKey: .filters) : .none
        }

        /// Fähigkeiten des gewählten Suchwegs; nil, wenn er nicht existiert.
        var capabilities: BrickSearchCapabilities? {
            BrickSearchCapabilities.of(algorithm: algorithm, mode: mode)
        }
    }

    /// Suchbereich und Parallelisierung; Dateiblock `run`.
    struct Run: Codable, Equatable, Sendable {
        var start: Edge = 1
        var end: Edge = 1_000
        var workers = BrickSearchConfiguration.defaultWorkers
        var rangeSize = BrickSearchConfiguration.defaultRangeSize

        init(start: Edge = 1, end: Edge = 1_000,
             workers: Int = BrickSearchConfiguration.defaultWorkers, rangeSize: Int = BrickSearchConfiguration.defaultRangeSize) {
            self.start = start
            self.end = end
            self.workers = workers
            self.rangeSize = rangeSize
        }

        /// Liest den Block; `start` und `end` sind Pflicht.
        /// - Parameter decoder: Decoder des Blocks `run`.
        /// - Throws: DecodingError bei fehlenden oder ungültigen Werten.
        init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            start = try values.decode(Edge.self, forKey: .start)
            end = try values.decode(Edge.self, forKey: .end)
            // `contains` + `decode`: ein explizites null ist ungültig statt Default.
            workers = try values.contains(.workers) ? values.decode(Int.self, forKey: .workers) : BrickSearchConfiguration.defaultWorkers
            rangeSize = try values.contains(.rangeSize) ? values.decode(Int.self, forKey: .rangeSize) : BrickSearchConfiguration.defaultRangeSize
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

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `general`.
            /// - Throws: DecodingError bei ungültigen Werten.
            init(from decoder: any Decoder) throws {
                let values = try decoder.container(keyedBy: CodingKeys.self)
                cancellation = try values.decodeIfPresent(Bool.self, forKey: .cancellation) ?? true
                progress = try values.decodeIfPresent(Bool.self, forKey: .progress) ?? true
                signposts = try values.decodeIfPresent(Bool.self, forKey: .signposts) ?? false
            }
        }

        /// Add-ons, die nur bestimmte Suchwege nutzen; Block `path`.
        struct Path: Codable, Equatable, Sendable {
            /// Alle Wege außer Brute Force/Direkt.
            var tripletCount = true
            /// Nur SidePairs.
            var sidePairCapacity = 4
            /// Nur Brute Force; standardmäßig aus.
            var filterStatistics = false

            init() {}

            /// Liest den Block mit Defaults für fehlende Felder.
            /// - Parameter decoder: Decoder des Blocks `path`.
            /// - Throws: DecodingError bei ungültigen Werten.
            init(from decoder: any Decoder) throws {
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

        /// Frühere flache Felder im Block `addOns`.
        private enum LegacyKeys: String, CodingKey {
            case cancellation, progress, tripletCount, sidePairCapacity, filterStatistics, signposts
        }

        /// Liest den Block mit Defaults für fehlende Felder.
        /// - Parameter decoder: Decoder des Blocks `addOns`.
        /// - Throws: DecodingError bei ungültigen Werten; ProfileError beim früheren flachen Block.
        init(from decoder: any Decoder) throws {
            guard try decoder.container(keyedBy: LegacyKeys.self).allKeys.isEmpty else {
                throw ProfileError(message: "Veraltetes Profilformat: Add-ons gehören in 'addOns.general' (cancellation, progress, signposts) und 'addOns.path' (tripletCount, sidePairCapacity, filterStatistics).")
            }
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

    /// Erstellt ein Profil aus Einzelwerten; fehlende Werte erhalten die Standards.
    init(name: String = "Standard", note: String = "", start: Edge = 1, end: Edge = 1_000,
         algorithm: BrickSearchAlgorithm = BrickSearchConfiguration.defaultAlgorithm,
         mode: BrickSearchMode = BrickSearchConfiguration.defaultMode,
         workers: Int = BrickSearchConfiguration.defaultWorkers, rangeSize: Int = BrickSearchConfiguration.defaultRangeSize,
         filters: Filters = .none, addOns: AddOns = AddOns()) {
        self.name = name
        self.note = note
        self.search = Search(algorithm: algorithm, mode: mode, filters: filters)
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
                filters: search.filters.coreFilters, workers: run.workers, rangeSize: run.rangeSize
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
    /// Felder früherer Formate auf oberster Ebene.
    private enum LegacyKeys: String, CodingKey {
        case start, end, algorithm, mode, filters, workers, rangeSize, progress, tripletCount, sidePairCapacity
    }

    /// Liest das aktuelle Profilformat mit Blöcken `search`, `run` und `addOns`.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Werten;
    ///   ProfileError bei früheren Formaten.
    init(from decoder: any Decoder) throws {
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        guard legacy.allKeys.isEmpty else {
            throw ProfileError(message: "Veraltetes Profilformat: Suchweg gehört in 'search' (algorithm, mode, filters), Bereich in 'run' (start, end, workers, rangeSize).")
        }
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        note = try values.decodeIfPresent(String.self, forKey: .note) ?? ""
        search = try values.decode(Search.self, forKey: .search)
        run = try values.decode(Run.self, forKey: .run)
        addOns = try values.decodeIfPresent(AddOns.self, forKey: .addOns) ?? AddOns()
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
