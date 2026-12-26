import EulerZiegelCore
import Foundation

/// Schreibregel eines Laufs mit Ablage: wann berechnete Ergebnisse gesichert werden.
struct SavePolicy: Sendable {
    /// Höchstalter eines ungesicherten Ergebnisses; `.zero` sichert sofort.
    var window: Duration
    /// Höchstzahl ungesicherter Ergebnisse; ein voller Puffer sichert beim Hinzufügen.
    var limit: Int

    /// - Parameters:
    ///   - window: Frist bis zum Sichern, Standard 10 s.
    ///   - limit: Obergrenze ungesicherter Ergebnisse, Standard 256.
    init(window: Duration = .seconds(10), limit: Int = 256) {
        self.window = window
        self.limit = max(1, limit)
    }
}

/// Sammelt berechnete Ergebnisse eines Laufs und sichert sie gebündelt in der Ablage.
///
/// Gesichert wird, sobald das älteste Ergebnis die Frist erreicht, der Puffer voll ist,
/// die Pause bestätigt ist oder der Lauf endet; nach Stop oder Fehler alle vollständig
/// empfangenen Ergebnisse. Jede Gruppe erhält eine eigene Transaktion. Nach einem
/// Schreibfehler bleiben die nicht gesicherten Gruppen offen; der Fehler beendet den Lauf
/// beim nächsten `add` oder `flush`. Nur Gesichertes zählt für `Coverage`; nach einem
/// Absturz bleibt der Rest offen und wird beim nächsten Lauf nachgerechnet.
final class WriteBuffer<Item: Sendable>: @unchecked Sendable {
    private let policy: SavePolicy
    private let group: ([Item]) -> [Item]
    private let record: (Item) throws -> ClosedRange<Edge>
    private let saved: @Sendable ([ClosedRange<Edge>]) -> Void
    /// Hält auch während des Schreibens; ein Lieferant wartet so bei vollem Puffer auf SQLite.
    private let lock = NSLock()
    private var pending: [Item] = []
    private var oldest: ContinuousClock.Instant?
    private var failure: (any Error)?

    /// - Parameters:
    ///   - policy: Frist und Obergrenze.
    ///   - group: Ordnet und vereinigt die ausstehenden Ergebnisse vor dem Schreiben.
    ///   - record: Sichert eine Gruppe in einer Transaktion und liefert ihren Bereich.
    ///   - saved: Meldet die Bereiche jedes erfolgreichen Schreibvorgangs.
    init(policy: SavePolicy, group: @escaping ([Item]) -> [Item] = { $0 },
         record: @escaping (Item) throws -> ClosedRange<Edge>,
         saved: @escaping @Sendable ([ClosedRange<Edge>]) -> Void) {
        self.policy = policy
        self.group = group
        self.record = record
        self.saved = saved
    }

    /// Nimmt ein berechnetes Ergebnis an; ein früherer Schreibfehler beendet den Lauf.
    func add(_ item: Item) throws {
        try locked { written in
            if let failure { throw failure }
            pending.append(item)
            if oldest == nil { oldest = .now }
            if pending.count >= policy.limit || policy.window == .zero { try write(into: &written) }
        }
    }

    /// Sichert nach Ablauf der Frist oder bei bestätigter Pause; Fehler meldet das nächste `add`.
    /// - Returns: Ob dieser Schreibvorgang fehlschlug.
    @discardableResult
    func tick(pausing: Bool) -> Bool {
        (try? locked { written in
            guard failure == nil, let oldest, pausing || oldest.duration(to: .now) >= policy.window else { return }
            try write(into: &written)
        }) == nil
    }

    /// Sichert alle ausstehenden Ergebnisse.
    func flush() throws {
        try locked { written in
            if let failure { throw failure }
            try write(into: &written)
        }
    }

    /// Führt die Produktion aus und sichert dabei im Hintergrund nach Frist und bei Pause.
    /// Nach Stop oder Fehler werden die empfangenen Ergebnisse gesichert und der
    /// ursprüngliche Fehler weitergegeben.
    /// - Parameters:
    ///   - control: Optionale Steuerung; ihre bestätigte Pause löst das Sichern aus.
    ///   - pauseSaved: Meldet in einer bestätigten Pause, dass alles Empfangene gesichert ist
    ///     und keine Schreibtransaktion mehr offen ist, z. B. bevor die CLI den Prozess anhält.
    ///   - produce: Liefert die Ergebnisse über `add`.
    func drive(control: EulerCore.RunControl?, pauseSaved: @escaping @Sendable () -> Void = {},
               _ produce: () async throws -> Void) async throws {
        let watcher = Task.detached(priority: .userInitiated) { [self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(20))
                // Erst die bestätigte Pause: Dann sind alle vergebenen Teile eingetroffen.
                let pausing = control?.state == .paused
                if tick(pausing: pausing) {
                    // Ein pausierter Lauf läuft weiter, damit das nächste `add` den Fehler meldet.
                    control?.resume()
                    return
                }
                if pausing { pauseSaved() }
            }
        }
        // Der Beobachter hält den Puffer und damit dessen Ablage. Erst abwarten, dann zurückkehren:
        // So ist die Verbindung nach dem Lauf freigegeben, bevor ein Aufrufer die Datei erneut öffnet.
        do {
            try await produce()
        } catch {
            watcher.cancel()
            await watcher.value
            try? flush()
            throw error
        }
        watcher.cancel()
        await watcher.value
        try flush()
    }

    /// Führt `body` unter der Sperre aus und meldet danach die gesicherten Bereiche,
    /// auch wenn ein späterer Schreibvorgang fehlschlug.
    private func locked(_ body: (inout [ClosedRange<Edge>]) throws -> Void) throws {
        var written: [ClosedRange<Edge>] = []
        defer { if !written.isEmpty { saved(written) } }
        try lock.withLock { try body(&written) }
    }

    /// Unter der Sperre aufrufen; sammelt die gesicherten Bereiche in `written`.
    private func write(into written: inout [ClosedRange<Edge>]) throws {
        guard !pending.isEmpty else { return }
        let groups = group(pending)
        for (index, item) in groups.enumerated() {
            do {
                written.append(try record(item))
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
