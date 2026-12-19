// Versuchsfassung von Sources/Storage/StoredSearch.swift mit zeitgesteuertem Schreibpuffer.
// build.sh kompiliert diese Datei anstelle der Projektdatei. Ohne STORE_MS gilt der normale Ablauf.
import EulerZiegelCore
import Foundation

/// Gemeinsamer Ablauf einer Suche mit Ergebnisablage für CLI und GUI.
///
/// Rechnet nur die fehlenden Bereiche, legt jeden gelieferten Batch sofort ab und
/// schließt den Lauf mit Dauer und Status ab; abgebrochene Läufe lassen sich fortsetzen.
struct StoredSearch {
    /// Ablage, für die gesucht wird.
    let store: SQLiteStore
    /// Vollständige Konfiguration des Laufs.
    let configuration: EulerCore.Configuration
    /// Bereits vor dem Lauf abgedeckte Bereiche.
    let coverage: EulerCore.Coverage
    /// Konfiguration nur der fehlenden Bereiche; nil, wenn nichts fehlt.
    let remaining: EulerCore.Configuration?

    /// Lädt die Ablage und bestimmt die fehlenden Bereiche.
    /// - Parameters:
    ///   - url: Pfad der Ablage.
    ///   - configuration: Gewünschte Suche; ihre Auswahl begrenzt die Bereiche.
    /// - Throws: Lese-, Konsistenz- oder Vertragsfehler.
    init(url: URL, configuration: EulerCore.Configuration) throws {
        try self.init(store: SQLiteStore(url: url), configuration: configuration)
    }

    /// Ermittelt die noch fehlenden Bereiche einer bereits geöffneten Ablage.
    /// - Parameters:
    ///   - store: Vom Benutzer gewählte Ablage.
    ///   - configuration: Gewünschte Suche einschließlich Bereichsauswahl.
    /// - Throws: Lese- oder Vertragsfehler.
    init(store: SQLiteStore, configuration: EulerCore.Configuration) throws {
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
    ///   - control: Optionale Pausensteuerung des Laufs.
    ///   - deliver: Erhält jeden abgelegten Batch, z. B. für Ausgabe und Zählung.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts fehlte.
    /// - Throws: Such-, Abbruch- oder Schreibfehler, gegebenenfalls zusammen mit einem Abschlussfehler.
    @discardableResult
    func run(profileName: String, addOns: EulerCore.AddOns, control: EulerCore.RunControl? = nil,
                      deliver: (EulerCore.Batch) async throws -> Void) async throws -> SearchRun? {
        guard let remaining else { return nil }
        let run = SearchRun(profileName: profileName, contract: remaining.contract,
                                 execution: .init(configuration: remaining, addOns: addOns))
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { (control?.elapsed(since: started) ?? started.duration(to: clock.now)).inSeconds }
        guard let buffer = WriteBuffer(store: store, run: run.id) else {
            do {
                try await EulerCore.forEachBatch(remaining, addOns: addOns, control: control) { batch in
                    try store.record(batch, run: run.id)
                    try await deliver(batch)
                }
                try Task.checkCancellation()
            } catch {
                return try store.complete(run, seconds: seconds(), failure: error)
            }
            return try store.complete(run, seconds: seconds(), failure: nil)
        }
        // Der Wächter hält die Frist auch ohne Folgelieferung ein und schreibt bei Pause.
        let watcher = Task.detached(priority: .userInitiated) {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(20))
                // Erst die bestätigte Pause: dann sind alle vergebenen Teile eingetroffen.
                buffer.tick(pausing: control?.state == .paused)
            }
        }
        do {
            try await EulerCore.forEachBatch(remaining, addOns: addOns, control: control) { batch in
                try buffer.add(batch)
                try await deliver(batch)
            }
            try Task.checkCancellation()
            watcher.cancel()
            try buffer.flush()
        } catch {
            // Produktion ist beendet. Vollständig empfangene Teile sichern, dann abschließen.
            watcher.cancel()
            try? buffer.flush()
            return try store.complete(run, seconds: seconds(), failure: error)
        }
        return try store.complete(run, seconds: seconds(), failure: nil)
    }
}

/// Sammelt berechnete Teile eines Laufs und schreibt sie nach Frist, bei vollem Puffer,
/// bei Pause sowie am Ende. Direkt benachbarte Teile werden vor dem Schreiben vereinigt.
/// Nur geschriebene Teile zählen für `Coverage`; nach einem Absturz bleibt der Rest offen.
final class WriteBuffer: @unchecked Sendable {
    private let store: SQLiteStore
    private let run: UUID
    private let window: Duration
    private let limit: Int
    /// Hält auch während des Schreibens. Ein Lieferant wartet so bei vollem Puffer auf SQLite.
    private let lock = NSLock()
    private var pending: [EulerCore.Batch] = []
    private var oldest: ContinuousClock.Instant?
    private var failure: (any Error)?

    /// - Returns: nil ohne `STORE_MS`; dann wird jeder Batch sofort abgelegt.
    init?(store: SQLiteStore, run: UUID) {
        let environment = ProcessInfo.processInfo.environment
        guard let value = environment["STORE_MS"], let ms = Int(value), ms > 0 else { return nil }
        self.store = store
        self.run = run
        window = .milliseconds(ms)
        limit = environment["STORE_MAX"].flatMap(Int.init) ?? 256
    }

    /// Nimmt ein berechnetes Teil an. Ein früherer Schreibfehler beendet den Lauf.
    func add(_ batch: EulerCore.Batch) throws {
        try lock.withLock {
            if let failure { throw failure }
            pending.append(batch)
            if oldest == nil { oldest = .now }
            Measurement.received.withLock { $0 += batch.edges.count }
            Measurement.maxPending.withLock { $0 = max($0, pending.count) }
            if pending.count >= limit { try write() }
        }
    }

    /// Schreibt nach Ablauf der Frist oder bei angeforderter Pause.
    func tick(pausing: Bool) {
        lock.withLock {
            guard failure == nil, let oldest, pausing || oldest.duration(to: .now) >= window else { return }
            try? write()
        }
    }

    /// Schreibt alle ausstehenden Teile.
    func flush() throws {
        try lock.withLock {
            if let failure { throw failure }
            try write()
        }
    }

    /// Unter der Sperre aufrufen. Jede zusammenhängende Gruppe erhält eine eigene Transaktion.
    /// Nach einem Fehler bleiben die nicht geschriebenen Gruppen unbestätigt.
    private func write() throws {
        let parts = pending.sorted { $0.edges.lowerBound < $1.edges.lowerBound }
        var groups: [EulerCore.Batch] = []
        for part in parts {
            if let last = groups.last, last.edges.upperBound + 1 == part.edges.lowerBound {
                groups[groups.count - 1] = last.joined(with: part)
            } else {
                groups.append(part)
            }
        }
        for (index, group) in groups.enumerated() {
            do {
                try store.record(group, run: run)
            } catch {
                failure = error
                pending = Array(groups[index...])
                throw error
            }
        }
        pending.removeAll()
        oldest = nil
    }
}
