import EulerZiegelCore
import Foundation

/// Ort der Ergebnisablage für CLI und GUI.
///
/// Einen festen Ort gibt es nicht: Die GUI öffnet und legt Datenbanken per Dialog an, die CLI
/// erwartet `--store <Datei>`. Die Umgebungsvariable `EULERZIEGEL_STORE` nennt die Datenbank
/// für `--store` ohne Pfad und für den Start der GUI, schaltet die Ablage aber nicht ein; die
/// Schemes setzen sie für `develop` auf `<Projekt>/Daten/dev.sqlite`.
enum StoreLocation {
    /// Umgebungsvariable mit dem Pfad der Datenbank.
    static let environmentKey = "EULERZIEGEL_STORE"

    /// Datenbank aus `EULERZIEGEL_STORE`.
    /// - Parameter environment: Umgebung des Prozesses.
    /// - Returns: Dateipfad; nil, wenn die Variable fehlt oder leer ist.
    static func fromEnvironment(_ environment: [String: String] = ProcessInfo.processInfo.environment) -> URL? {
        guard let path = environment[environmentKey], !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path)
    }

    /// Bestimmt die Ablage und legt ihren Ordner bei Bedarf an.
    /// - Parameters:
    ///   - path: Eigener Dateipfad; nil für die Datenbank aus `EULERZIEGEL_STORE`.
    ///   - environment: Umgebung des Prozesses.
    /// - Returns: Dateipfad der Ablage.
    /// - Throws: `StoreError.missingLocation` ohne Pfad und ohne Variable; Fehler beim Anlegen des Ordners.
    static func resolve(path: String?, environment: [String: String] = ProcessInfo.processInfo.environment) throws -> URL {
        guard let url = path.map({ URL(fileURLWithPath: $0) }) ?? fromEnvironment(environment) else {
            throw StoreError.missingLocation
        }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        return url
    }
}
