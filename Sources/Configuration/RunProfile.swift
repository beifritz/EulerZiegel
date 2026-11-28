import EulerZiegelCore
import Foundation

/// Liest und formatiert ganzzahlige Benutzereingaben mit regionaler Gruppierung.
enum InputNumber {
    /// Liest ungegruppierte oder korrekt regional gruppierte ganze Zahlen.
    /// - Parameters:
    ///   - text: Eingabe einschließlich optionaler äußerer Leerzeichen.
    ///   - locale: Region für das Gruppierungszeichen.
    /// - Returns: Die Zahl oder nil bei ungültiger Eingabe.
    static func parse(_ text: String, locale: Locale = .current) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value = Int(trimmed) { return value }
        guard let separator = locale.groupingSeparator, !separator.isEmpty,
              trimmed.contains(separator) else { return nil }
        let ungrouped = trimmed.replacingOccurrences(of: separator, with: "")
        guard let value = Int(ungrouped),
              value.formatted(.number.locale(locale)) == trimmed else { return nil }
        return value
    }

    /// Formatiert eine ganze Zahl mit regionalem Gruppierungszeichen.
    /// - Parameters:
    ///   - value: Darzustellende Zahl.
    ///   - locale: Region für die Darstellung.
    /// - Returns: Formatierte Zahl.
    static func format(_ value: Int, locale: Locale = .current) -> String {
        value.formatted(.number.locale(locale))
    }
}

/// Gemeinsames Laufprofil; fachliche Suchregeln gehören dem Core.
struct RunProfile: Codable, Equatable, Sendable {
    /// Dateidarstellung der unabhängig kombinierbaren Seitenpaarfilter.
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
    var start = 1
    var end = 1_000
    var algorithm = BrickSearchConfiguration.defaultAlgorithm
    var mode = BrickSearchConfiguration.defaultMode
    var workers = BrickSearchConfiguration.defaultWorkers
    var rangeSize = BrickSearchConfiguration.defaultRangeSize
    var filters: Filters = .none

    /// Übersetzt das Profil in einen unveränderlichen, geprüften Suchauftrag.
    /// - Returns: Suchkonfiguration für CLI und GUI.
    /// - Throws: ProfileError mit einer verständlichen Konfigurationsmeldung.
    func configuration() throws -> BrickSearchConfiguration {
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
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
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
        start = try values.decode(Int.self, forKey: .start)
        end = try values.decode(Int.self, forKey: .end)
        algorithm = try values.decode(BrickSearchAlgorithm.self, forKey: .algorithm)
        mode = try values.decode(BrickSearchMode.self, forKey: .mode)
        workers = try values.contains(.workers)
            ? values.decode(Int.self, forKey: .workers) : BrickSearchConfiguration.defaultWorkers
        rangeSize = try values.contains(.rangeSize)
            ? values.decode(Int.self, forKey: .rangeSize) : BrickSearchConfiguration.defaultRangeSize
        filters = try values.contains(.filters) ? values.decode(Filters.self, forKey: .filters) : .none
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
