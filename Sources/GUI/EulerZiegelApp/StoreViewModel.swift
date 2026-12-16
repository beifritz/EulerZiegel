import Foundation
import Observation

/// Verwaltet die auf Anfrage geöffnete Ergebnisablage unabhängig vom Scan.
@MainActor
@Observable
final class StoreViewModel {
    private(set) var store: BrickStoreSQLite?
    var storeURL: URL? { store?.url }
    private(set) var series: [BrickStoreSQLite.Series] = []
    /// Neueste Läufe zuerst.
    private(set) var runs: [BrickSearchRun] = []
    private(set) var isLoading = false
    var errorMessage: String?

    /// Ersetzt die bisherige Ablage erst nach vollständigem Einlesen.
    /// - Parameter url: Vom Benutzer gewählte SQLite-Datei.
    /// - Throws: Fehler beim Öffnen, Prüfen oder Lesen der Ablage.
    func open(url: URL) async throws {
        try await load { try BrickStoreSQLite(url: url) }
    }

    /// Aktualisiert den Bestand, sofern eine Ablage geöffnet ist.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func reload() async throws {
        guard let store else { return }
        try await load { store }
    }

    /// Führt nur einen Ladevorgang gleichzeitig aus und behält bei Fehlern den letzten Bestand.
    /// - Parameter source: Öffnet eine neue Ablage oder liefert die aktuelle.
    /// - Throws: Der in der Oberfläche angezeigte Ablagefehler.
    private func load(_ source: @Sendable @escaping () throws -> BrickStoreSQLite) async throws {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            // Die SQLite-Konsistenzprüfung kann bei großen Ablagen länger dauern.
            let snapshot = try await Task.detached(priority: .userInitiated) {
                let store = try source()
                return try (store, store.series(), Array(store.runs().reversed()))
            }.value
            (store, series, runs) = snapshot
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}
