import EulerZiegelCore
import Foundation

/// Ort der Ergebnisablage für CLI und GUI.
///
/// Die zentrale Dev-Datenbank liegt unter `<Projekt>/Daten/dev.sqlite` (von git
/// ausgenommen). Den Projektordner schreibt die Build-Phase „Build-Info“ des Core als
/// `EZProjectDirectory` in dessen Info.plist. Die Umgebungsvariable `EULERZIEGEL_STORE`
/// ersetzt diesen Ort, schaltet die Ablage aber nicht ein.
enum StoreLocation {
    /// Umgebungsvariable, die den Ort der zentralen Datenbank ersetzt.
    static let environmentKey = "EULERZIEGEL_STORE"

    /// Pfad der zentralen Datenbank.
    /// - Parameter environment: Umgebung des Prozesses.
    /// - Returns: Dateipfad.
    /// - Throws: `BrickSearchStoreError`, wenn weder Umgebungsvariable noch Projektordner bekannt sind.
    static func central(environment: [String: String] = ProcessInfo.processInfo.environment) throws -> URL {
        if let path = environment[environmentKey], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        guard let project = Bundle(identifier: "de.beifritz.EulerZiegelCore")?.infoDictionary?["EZProjectDirectory"] as? String,
              !project.isEmpty else {
            throw BrickSearchStoreError.inconsistent(
                "Projektordner unbekannt; Ablagepfad mit --store <Datei> oder \(environmentKey) angeben")
        }
        return URL(fileURLWithPath: project).appendingPathComponent("Daten/dev.sqlite")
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
