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
    private(set) var brickCount = 0
    var checkRunCount: Int { runs.count { $0.checkedSeries != nil } }
    var checkedRangeCount: Int { series.reduce(0) { $0 + $1.checkedRanges } }
    private(set) var isLoading = false
    /// Verhindert einen Wechsel der Zielablage bis zum Abschluss des Schreibvorgangs.
    var isSaving = false
    var errorMessage: String?

    /// Ersetzt die bisherige Ablage erst nach vollständigem Einlesen.
    /// - Parameter url: Vom Benutzer gewählte SQLite-Datei.
    /// - Throws: Fehler beim Öffnen, Prüfen oder Lesen der Ablage.
    func open(url: URL) async throws {
        guard !isSaving else { return }
        try await load { try BrickStoreSQLite(url: url) }
    }

    /// Aktualisiert den Bestand, sofern eine Ablage geöffnet ist.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func reload() async throws {
        guard let store else { return }
        try await load { store }
    }

    /// Liest nur die Ziegel der ausgewählten Reihe außerhalb des Hauptthreads.
    /// - Parameter series: Vollständiger Reihenname.
    /// - Returns: Tabellenzeilen in Kantenreihenfolge, ohne Ablage eine leere Liste.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func bricks(series: String) async throws -> [BrickRow] {
        guard let store else { return [] }
        return try await Task.detached(priority: .userInitiated) {
            try store.bricks(series: series).map(BrickRow.init)
        }.value
    }

    /// Liest die Rechenzeiten der Bereiche eines Laufs außerhalb des Hauptthreads.
    /// - Parameter run: Laufkennung.
    /// - Returns: Anzahl, Summe und längste Rechenzeit; nil ohne Ablage oder ohne erfasste Zeiten.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func rangeTimes(run: UUID) async throws -> (count: Int, total: Double, longest: Double)? {
        guard let store else { return nil }
        return try await Task.detached(priority: .userInitiated) {
            try store.rangeTimes(run: run)
        }.value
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
                return try (store, store.series(), Array(store.runs().reversed()), store.brickCount())
            }.value
            (store, series, runs, brickCount) = snapshot
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}
