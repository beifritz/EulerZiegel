import EulerZiegelCore
import Foundation

/// Gemeinsamer Ablauf einer Suche mit Ergebnisablage für CLI und GUI.
///
/// Rechnet nur die fehlenden Bereiche, legt jeden gelieferten Batch sofort ab und
/// schließt den Lauf mit Dauer und Status ab; abgebrochene Läufe lassen sich fortsetzen.
struct StoredSearch {
    /// Ablage, für die gesucht wird.
    let store: BrickStoreSQLite
    /// Vollständige Konfiguration des Laufs.
    let configuration: BrickSearchConfiguration
    /// Bereits vor dem Lauf abgedeckte Bereiche.
    let coverage: BrickSearchCoverage
    /// Konfiguration nur der fehlenden Bereiche; nil, wenn nichts fehlt.
    let remaining: BrickSearchConfiguration?

    /// Lädt die Ablage und bestimmt die fehlenden Bereiche.
    /// - Parameters:
    ///   - url: Pfad der Ablage.
    ///   - configuration: Gewünschte Suche; ihre Auswahl begrenzt die Bereiche.
    /// - Throws: Lese-, Konsistenz- oder Vertragsfehler.
    init(url: URL, configuration: BrickSearchConfiguration) throws {
        try self.init(store: BrickStoreSQLite(url: url), configuration: configuration)
    }

    /// Ermittelt die noch fehlenden Bereiche einer bereits geöffneten Ablage.
    /// - Parameters:
    ///   - store: Vom Benutzer gewählte Ablage.
    ///   - configuration: Gewünschte Suche einschließlich Bereichsauswahl.
    /// - Throws: Lese- oder Vertragsfehler.
    init(store: BrickStoreSQLite, configuration: BrickSearchConfiguration) throws {
        self.store = store
        self.configuration = configuration
        coverage = try store.coverage(for: configuration.contract)
        remaining = try configuration.remaining(after: coverage)
    }

    /// Fehlende Bereiche vor dem Lauf.
    var missing: [ClosedRange<Edge>] { remaining?.selection ?? [] }

    /// Führt die Suche für die fehlenden Bereiche aus und legt jeden Batch ab.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `remaining` passen.
    ///   - deliver: Erhält jeden abgelegten Batch, z. B. für Ausgabe und Zählung.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts fehlte.
    /// - Throws: Such-, Abbruch- oder Schreibfehler; der Lauf ist dann bereits mit Status abgeschlossen.
    @discardableResult
    func run(profileName: String, addOns: BrickSearchAddOns,
                      deliver: (BrickSearchBatch) async throws -> Void) async throws -> BrickSearchRun? {
        guard let remaining else { return nil }
        let run = BrickSearchRun(profileName: profileName, contract: remaining.contract)
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double {
            let duration = started.duration(to: clock.now)
            return Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        }
        do {
            for try await batch in EulerCore.batches(remaining, addOns: addOns) {
                try store.record(batch, run: run.id)
                try await deliver(batch)
            }
            try Task.checkCancellation()
            try store.finish(run: run.id, seconds: seconds(), status: .finished)
        } catch {
            try? store.finish(run: run.id, seconds: seconds(), status: error is CancellationError ? .cancelled : .failed)
            throw error
        }
        return try store.runs().first { $0.id == run.id }
    }
}
