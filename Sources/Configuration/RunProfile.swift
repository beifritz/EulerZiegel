import Foundation
import EulerZiegelCore

/// Gemeinsames, versioniertes Suchprofil für CLI und GUI.
struct RunProfile: Codable, Equatable, Sendable {
    /// Im Dateiformat unterstützte Suchverfahren.
    enum Strategy: String, Codable, Sendable {
        case euclid
        case bruteForce = "brute-force"
    }

    /// Im Dateiformat unterstützte Paritätsstrategien.
    enum Parity: String, Codable, Sendable {
        case none
        case oddStride = "odd-stride"
    }

    var version = 1
    var name = "Standard"
    var start = 1
    var end = 1_000
    var strategy: Strategy = .euclid
    var parity: Parity = .oddStride

    /// Übersetzt die Dateidarstellung in die bestehende Core-API.
    var coreStrategy: BrickSearchStrategy {
        switch strategy {
        case .euclid: .euclid
        case .bruteForce: .bruteForce(parity: parity == .none ? .none : .oddStride)
        }
    }

    /// Prüft Formatversion, Namen und Suchbereich vor dem Verwenden oder Speichern.
    /// - Throws: Ein verständlicher Fehler bei ungültigen Einstellungen.
    func validate() throws {
        guard version == 1 else {
            throw ProfileError(message: "Profilversion \(version) wird nicht unterstützt. Erwartet wird Version 1.")
        }
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ProfileError(message: "Bitte einen Profilnamen angeben.")
        }
        guard start > 0, end >= start else {
            throw ProfileError(message: "Der Startwert muss positiv sein; der Endwert darf nicht kleiner sein.")
        }
    }
}

/// Gemeinsame Fehlermeldung für ungültige Profile und Eingaben.
struct ProfileError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
