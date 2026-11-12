import Foundation

/// Liest und schreibt JSON-Profile unabhängig von CLI, GUI und Rechenkern.
enum RunProfileStore {
    /// Dekodiert ein Profil und prüft dessen fachliche Einstellungen.
    /// - Parameter data: JSON-Daten des Profils.
    /// - Returns: Ein gültiges Profil.
    /// - Throws: Ein Format- oder Validierungsfehler.
    static func decode(_ data: Data) throws -> RunProfile {
        let profile: RunProfile
        do {
            profile = try JSONDecoder().decode(RunProfile.self, from: data)
        } catch let error as DecodingError {
            throw ProfileError(message: "Ungültiges JSON-Profil: \(description(for: error))")
        }
        try profile.validate()
        return profile
    }

    /// Lädt ein validiertes Profil von einer Datei.
    /// - Parameter url: URL der JSON-Datei.
    /// - Returns: Ein gültiges Profil.
    /// - Throws: Ein Datei-, Format- oder Validierungsfehler.
    static func load(from url: URL) throws -> RunProfile {
        try decode(Data(contentsOf: url))
    }

    /// Erzeugt lesbares JSON, nachdem das Profil validiert wurde.
    /// - Parameter profile: Zu speicherndes Profil.
    /// - Returns: JSON-Daten.
    /// - Throws: Ein Validierungs- oder Kodierungsfehler.
    static func encode(_ profile: RunProfile) throws -> Data {
        try profile.validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(profile)
    }

    /// Speichert ein Profil atomar, damit keine teilweise geschriebene Datei entsteht.
    /// - Parameters:
    ///   - profile: Zu speicherndes Profil.
    ///   - url: Ziel der JSON-Datei.
    /// - Throws: Ein Validierungs-, Kodierungs- oder Dateifehler.
    static func save(_ profile: RunProfile, to url: URL) throws {
        try encode(profile).write(to: url, options: .atomic)
    }

    private static func description(for error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, _):
            "Das Feld '\(key.stringValue)' fehlt."
        case .typeMismatch(_, let context), .valueNotFound(_, let context):
            "Falscher oder fehlender Wert bei '\(context.codingPath.map(\.stringValue).joined(separator: "."))'."
        case .dataCorrupted(let context):
            context.codingPath.isEmpty
                ? "Die Datei enthält kein gültiges JSON."
                : "Ungültiger Wert bei '\(context.codingPath.map(\.stringValue).joined(separator: "."))'."
        @unknown default:
            "Die Datei kann nicht gelesen werden."
        }
    }
}
