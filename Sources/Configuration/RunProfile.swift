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

    /// Add-on-Einstellungen; Dateiblock `addOns`.
    struct AddOns: Codable, Equatable, Sendable {
        /// Übergeordneter Schalter; aus läuft die Grundfunktion.
        var enabled = true
        /// Abbruchprüfung innerhalb eines Bereichs, sofern der Suchweg Hooks verwendet.
        var cancellation = true
        var progress = true
        var tripletCount = true
        var sidePairCapacity = 4
        /// Zählt bei Brute Force die Arbeit der Filter; standardmäßig aus.
        var filterStatistics = false
        /// Markiert Vorbereitung und Bereiche für Instruments; standardmäßig aus.
        var signposts = false

        /// Erstellt die Standardeinstellungen; alle Add-ons eingeschaltet.
        init() {}

        /// Liest den Block mit Defaults für fehlende Felder.
        /// - Parameter decoder: Decoder des Blocks `addOns`.
        /// - Throws: DecodingError bei ungültigen Werten.
        init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            enabled = try values.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
            cancellation = try values.decodeIfPresent(Bool.self, forKey: .cancellation) ?? true
            progress = try values.decodeIfPresent(Bool.self, forKey: .progress) ?? true
            tripletCount = try values.decodeIfPresent(Bool.self, forKey: .tripletCount) ?? true
            sidePairCapacity = try values.decodeIfPresent(Int.self, forKey: .sidePairCapacity) ?? 4
            filterStatistics = try values.decodeIfPresent(Bool.self, forKey: .filterStatistics) ?? false
            signposts = try values.decodeIfPresent(Bool.self, forKey: .signposts) ?? false
        }
    }

    var name = "Standard"
    var note = ""
    var start: Edge = 1
    var end: Edge = 1_000
    var algorithm = BrickSearchConfiguration.defaultAlgorithm
    var mode = BrickSearchConfiguration.defaultMode
    var workers = BrickSearchConfiguration.defaultWorkers
    var rangeSize = BrickSearchConfiguration.defaultRangeSize
    var filters: Filters = .none
    var addOns = AddOns()

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> BrickSearchConfiguration {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        guard addOns.sidePairCapacity >= 0 else {
            throw ProfileError(message: "Die Seitenpaar-Reservierung darf nicht negativ sein.")
        }
        do {
            return try BrickSearchConfiguration(
                from: start, to: end, algorithm: algorithm, mode: mode,
                filters: filters.coreFilters, workers: workers, rangeSize: rangeSize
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
    /// Felder des früheren flachen Add-on-Formats.
    private enum LegacyKeys: String, CodingKey {
        case progress, tripletCount, sidePairCapacity
    }

    /// Liest das aktuelle Profilformat mit Defaults für optionale Einstellungen.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Werten;
    ///   ProfileError beim früheren flachen Add-on-Format.
    init(from decoder: any Decoder) throws {
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        guard legacy.allKeys.isEmpty else {
            throw ProfileError(message: "Veraltetes Profilformat: progress, tripletCount und sidePairCapacity gehören in den Block 'addOns'.")
        }
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        note = try values.decodeIfPresent(String.self, forKey: .note) ?? ""
        start = try values.decode(Edge.self, forKey: .start)
        end = try values.decode(Edge.self, forKey: .end)
        algorithm = try values.decode(BrickSearchAlgorithm.self, forKey: .algorithm)
        mode = try values.decode(BrickSearchMode.self, forKey: .mode)
        workers = try values.contains(.workers)
            ? values.decode(Int.self, forKey: .workers) : BrickSearchConfiguration.defaultWorkers
        rangeSize = try values.contains(.rangeSize)
            ? values.decode(Int.self, forKey: .rangeSize) : BrickSearchConfiguration.defaultRangeSize
        filters = try values.contains(.filters) ? values.decode(Filters.self, forKey: .filters) : .none
        if (try? values.decode(Bool.self, forKey: .addOns)) != nil {
            throw ProfileError(message: "Veraltetes Profilformat: 'addOns' ist ein Block mit enabled, cancellation, progress, tripletCount und sidePairCapacity.")
        }
        addOns = try values.decodeIfPresent(AddOns.self, forKey: .addOns) ?? AddOns()
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
