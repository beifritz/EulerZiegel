import EulerZiegelCore
import Foundation
import Synchronization

/// Gemeinsamer Ablauf einer Suche mit Ergebnisablage für CLI und GUI.
///
/// Rechnet nur die fehlenden Bereiche, meldet jeden Batch sofort als berechnet und sichert
/// ihn über einen `WriteBuffer`; angrenzende Batches werden dabei zu einem Bereich vereinigt,
/// die Ablage setzt das mit früher gesicherten Bereichen desselben Laufs fort. Schließt den Lauf
/// mit Dauer und Status ab; abgebrochene Läufe lassen sich fortsetzen.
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
        let open = try configuration.remaining(after: coverage)
        remaining = try open.flatMap { try SearchReservations.shared.excludingOthers(from: $0, store: store.url) }
    }

    /// Fehlende Bereiche vor dem Lauf.
    var missing: [ClosedRange<Edge>] { remaining?.selection ?? [] }

    /// Führt die Suche für die fehlenden Bereiche aus und sichert die Batches gebündelt.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `remaining` passen.
    ///   - control: Optionale Pausensteuerung des Laufs.
    ///   - saving: Frist und Obergrenze des Schreibpuffers.
    ///   - saved: Meldet die Bereiche jedes Schreibvorgangs.
    ///   - pauseSaved: Meldet in einer bestätigten Pause, dass alles Empfangene gesichert ist.
    ///   - computed: Erhält jeden berechneten Batch nach der Übergabe an den Schreibpuffer, z. B. für
    ///     Ausgabe und Zählung; `saved` kann diesen Batch schon vorher melden.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts fehlte.
    /// - Throws: Such-, Abbruch- oder Schreibfehler, gegebenenfalls zusammen mit einem Abschlussfehler.
    ///   Nach Stop oder Fehler sind alle vollständig empfangenen Batches gesichert.
    @discardableResult
    func run(profileName: String, addOns: EulerCore.AddOns, control: EulerCore.RunControl? = nil,
             saving: SavePolicy = .init(), saved: @escaping @Sendable ([ClosedRange<Edge>]) -> Void = { _ in },
             pauseSaved: @escaping @Sendable () -> Void = {},
             computed: (EulerCore.Batch) async throws -> Void) async throws -> SearchRun? {
        // Reserviert die Bereiche atomar gegen gleichzeitige Suchläufe dieses Prozesses; was ein
        // anderer Lauf inzwischen reserviert hat, entfällt hier.
        guard let planned = remaining,
              let (reservation, remaining) = try SearchReservations.shared.reserve(planned, store: store.url) else {
            return nil
        }
        defer { SearchReservations.shared.release(reservation) }
        let run = SearchRun(profileName: profileName, contract: remaining.contract,
                                 execution: .init(configuration: remaining, addOns: addOns))
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { (control?.elapsed(since: started) ?? started.duration(to: clock.now)).inSeconds }
        let store = store
        let buffer = WriteBuffer<EulerCore.Batch>(
            policy: saving, group: Self.joinedAdjacent,
            record: { batch in
                try store.record(batch, run: run.id)
                return batch.edges
            }, saved: saved)
        do {
            try await buffer.drive(control: control, pauseSaved: pauseSaved) {
                try await EulerCore.forEachBatch(remaining, addOns: addOns, control: control) { batch in
                    try buffer.add(batch)
                    try await computed(batch)
                }
                try Task.checkCancellation()
            }
        } catch {
            return try store.complete(run, seconds: seconds(), failure: error)
        }
        return try store.complete(run, seconds: seconds(), failure: nil)
    }

    /// Ordnet Batches aufsteigend und vereinigt direkt benachbarte, unabhängig von ihren Paketen.
    /// Weniger Schreibvorgänge; die Grenzen der Ablage hängen nicht von der Paketgröße ab.
    static func joinedAdjacent(_ batches: [EulerCore.Batch]) -> [EulerCore.Batch] {
        var groups: [EulerCore.Batch] = []
        for batch in batches.sorted(by: { $0.edges.lowerBound < $1.edges.lowerBound }) {
            if let last = groups.last, last.edges.upperBound + 1 == batch.edges.lowerBound {
                groups[groups.count - 1] = last.joined(with: batch)
            } else {
                groups.append(batch)
            }
        }
        return groups
    }
}

/// Bereiche laufender Suchläufe dieses Prozesses je Datenbankdatei und Reihe.
///
/// Zwei Fenster, die dieselbe Reihe gleichzeitig fortsetzen, rechnen so keine Bereiche doppelt:
/// Jeder Lauf reserviert beim Start seine fehlenden Bereiche, ohne die bereits reservierten,
/// und gibt sie am Ende frei. Was ein abgebrochener Lauf nicht mehr gesichert hat, bleibt eine
/// Lücke für den nächsten Lauf. Die Reservierung gilt nur im Prozess; CLI und GUI zugleich
/// schützt sie nicht (später andocken: Reservierungstabelle im Schema).
final class SearchReservations: Sendable {
    static let shared = SearchReservations()

    fileprivate struct Key: Hashable {
        let store: String
        let series: String
    }

    /// Kennung einer Reservierung für `release`.
    struct Token: Sendable {
        fileprivate let key: Key
        fileprivate let id: UUID
    }

    private let state = Mutex<[Key: [UUID: [ClosedRange<Edge>]]]>([:])

    private static func key(_ configuration: EulerCore.Configuration, store: URL) -> Key {
        Key(store: store.standardizedFileURL.resolvingSymlinksInPath().path, series: configuration.contract.series)
    }

    /// Entfernt die von anderen Läufen reservierten Bereiche aus der Auswahl.
    /// - Returns: Konfiguration der übrigen Bereiche; nil, wenn alles reserviert ist.
    func excludingOthers(from configuration: EulerCore.Configuration, store: URL) throws -> EulerCore.Configuration? {
        let key = Self.key(configuration, store: store)
        return try state.withLock { try Self.excluding($0[key, default: [:]].values.flatMap { $0 }, from: configuration) }
    }

    /// Reserviert die nicht anderweitig reservierten Bereiche der Auswahl.
    /// - Returns: Reservierung und Konfiguration der reservierten Bereiche; nil, wenn nichts übrig ist.
    func reserve(_ configuration: EulerCore.Configuration, store: URL) throws
        -> (Token, EulerCore.Configuration)? {
        let key = Self.key(configuration, store: store)
        return try state.withLock { reservations in
            let others = reservations[key, default: [:]].values.flatMap { $0 }
            guard let free = try Self.excluding(others, from: configuration) else { return nil }
            let token = Token(key: key, id: UUID())
            reservations[key, default: [:]][token.id] = free.selection
            return (token, free)
        }
    }

    /// Gibt eine Reservierung frei.
    func release(_ token: Token) {
        state.withLock { reservations in
            reservations[token.key]?[token.id] = nil
            if reservations[token.key]?.isEmpty == true { reservations[token.key] = nil }
        }
    }

    /// Auswahl ohne die reservierten Bereiche; überlappende Reservierungen werden zuvor auf die
    /// Auswahl beschnitten, damit sie eine überlappungsfreie Abdeckung bilden.
    private static func excluding(_ reserved: [ClosedRange<Edge>],
                                  from configuration: EulerCore.Configuration) throws -> EulerCore.Configuration? {
        let pieces = configuration.selection.flatMap { wanted in
            reserved.compactMap { range -> ClosedRange<Edge>? in
                let lower = Swift.max(wanted.lowerBound, range.lowerBound)
                let upper = Swift.min(wanted.upperBound, range.upperBound)
                return lower <= upper ? lower...upper : nil
            }
        }
        guard !pieces.isEmpty else { return configuration }
        return try configuration.remaining(after: EulerCore.Coverage(pieces))
    }
}
