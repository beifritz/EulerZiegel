import Foundation
import EulerZiegelCore
import Observation

/// Verwaltet die editierbaren Profileinstellungen und den aktuellen Suchlauf.
@MainActor
@Observable
final class ScanViewModel {
    var profileName = "Standard"
    var startText = "1"
    var endText = "1000"
    var strategy: RunProfile.Strategy = .euclid
    var parity: RunProfile.Parity = .oddStride
    var errorMessage: String?
    private(set) var brickCount = 0
    private(set) var isScanning = false
    private(set) var resultDescription = ""

    private var scanTask: Task<Void, Never>?

    /// Erstellt aus den Eingabefeldern ein geprüftes Profil.
    /// - Returns: Ein gültiges Profil.
    /// - Throws: Ein Fehler bei ungültigen Zahlen oder Profileinstellungen.
    func makeProfile() throws -> RunProfile {
        guard let start = Int(startText.trimmingCharacters(in: .whitespacesAndNewlines)),
              let end = Int(endText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw ProfileError(message: "Start und Ende müssen ganze Zahlen sein.")
        }
        let profile = RunProfile(
            name: profileName, start: start, end: end, strategy: strategy, parity: parity
        )
        try profile.validate()
        return profile
    }

    /// Lädt ein Profil vollständig, bevor die bisherigen Eingaben ersetzt werden.
    /// - Parameter url: Vom Dateidialog freigegebene JSON-Datei.
    func loadProfile(from url: URL) {
        guard !isScanning else { return }
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        do {
            let profile = try RunProfileStore.load(from: url)
            profileName = profile.name
            startText = String(profile.start)
            endText = String(profile.end)
            strategy = profile.strategy
            parity = profile.parity
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Startet die Suche mit einem unveränderlichen Abbild der aktuellen Einstellungen.
    func scan() {
        guard !isScanning else { return }
        let profile: RunProfile
        do {
            profile = try makeProfile()
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        errorMessage = nil
        isScanning = true
        brickCount = 0
        resultDescription = "\(profile.name): \(profile.start)…\(profile.end)"

        scanTask = Task {
            let bricks = await Task.detached(priority: .userInitiated) {
                EulerCore.runScan(
                    from: profile.start, to: profile.end, strategy: profile.coreStrategy
                )
            }.value

            guard !Task.isCancelled else { return }
            brickCount = bricks.count
            isScanning = false
            scanTask = nil
        }
    }

    /// Verwirft das Ergebnis des laufenden Tasks; der synchrone Core rechnet noch zu Ende.
    func stop() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        resultDescription = "Abgebrochen"
    }
}
