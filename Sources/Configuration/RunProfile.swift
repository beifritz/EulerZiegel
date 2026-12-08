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

    var name = "Standard"
    var note = ""
    var start: Edge = 1
    var end: Edge = 1_000
    var algorithm = BrickSearchConfiguration.defaultAlgorithm
    var mode = BrickSearchConfiguration.defaultMode
    var workers = BrickSearchConfiguration.defaultWorkers
    var rangeSize = BrickSearchConfiguration.defaultRangeSize
    var filters: Filters = .none
    var progress = true
    var addOns = true
    var tripletCount = true
    var sidePairCapacity = 4

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> BrickSearchConfiguration {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        guard sidePairCapacity >= 0 else {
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
    /// Liest das aktuelle Profilformat mit Defaults für optionale Einstellungen.
    /// - Parameter decoder: Decoder der Profildatei.
    /// - Throws: DecodingError bei fehlenden Pflichtfeldern oder ungültigen Werten.
    init(from decoder: any Decoder) throws {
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
        progress = try values.contains(.progress) ? values.decode(Bool.self, forKey: .progress) : true
        addOns = try values.contains(.addOns) ? values.decode(Bool.self, forKey: .addOns) : true
        tripletCount = try values.contains(.tripletCount) ? values.decode(Bool.self, forKey: .tripletCount) : true
        sidePairCapacity = try values.contains(.sidePairCapacity) ? values.decode(Int.self, forKey: .sidePairCapacity) : 4
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
