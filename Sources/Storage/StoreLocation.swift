import EulerZiegelCore
import Foundation

/// Ort der Ergebnisablage für CLI und GUI.
///
/// Die zentrale Datenbank liegt standardmäßig unter
/// `~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite`. Die Umgebungsvariable
/// `EULERZIEGEL_STORE` ersetzt diesen Ort, schaltet die Ablage aber nicht ein; die
/// CLI-Schemes setzen sie für `develop` auf `<Projekt>/Daten/dev.sqlite`.
enum StoreLocation {
    /// Umgebungsvariable, die den Ort der zentralen Datenbank ersetzt.
    static let environmentKey = "EULERZIEGEL_STORE"

    /// Pfad der zentralen Datenbank.
    /// - Parameter environment: Umgebung des Prozesses.
    /// - Returns: Dateipfad.
    /// - Throws: Fehler, wenn der Ordner „Application Support“ nicht bestimmt werden kann.
    static func central(environment: [String: String] = ProcessInfo.processInfo.environment) throws -> URL {
        if let path = environment[environmentKey], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        return try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            .appendingPathComponent("EulerZiegel/EulerZiegel.sqlite")
    }

    /// Bestimmt die Ablage und legt ihren Ordner bei Bedarf an.
    /// - Parameters:
    ///   - path: Eigener Dateipfad; nil für die zentrale Datenbank.
    ///   - environment: Umgebung des Prozesses.
    /// - Returns: Dateipfad der Ablage.
    /// - Throws: Fehler beim Bestimmen des Orts oder Anlegen des Ordners.
    static func resolve(path: String?, environment: [String: String] = ProcessInfo.processInfo.environment) throws -> URL {
        let url = try path.map { URL(fileURLWithPath: $0) } ?? central(environment: environment)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        return url
    }
}
