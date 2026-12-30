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
    let coverage: Coverage
    /// Konfiguration nur der fehlenden, nicht anderweitig reservierten Bereiche; nil, wenn nichts zu rechnen ist.
    let remaining: EulerCore.Configuration?
    /// Ob Bereiche fehlen, die alle gerade ein anderer laufender Suchlauf rechnet (`remaining` ist dann nil).
    let isReservedElsewhere: Bool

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
        let running = try store.runningRanges(series: configuration.contract.series)
        remaining = try open
            .flatMap { try SearchReservations.shared.excludingOthers(from: $0, store: store.url) }
            .flatMap { try SearchReservations.excluding(running, from: $0) }
        isReservedElsewhere = open != nil && remaining == nil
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
             computed: (EulerCore.Batch) async throws -> Void) async throws -> RunRecord? {
        // Reserviert die Bereiche atomar gegen gleichzeitige Suchläufe dieses Prozesses; was ein
        // anderer Lauf inzwischen reserviert hat, entfällt hier. Laufende Suchläufe anderer Prozesse
        // zieht `beginSearch` in derselben Transaktion ab, in der es den Lauf einträgt.
        guard let planned = remaining,
              let (reservation, reserved) = try SearchReservations.shared.reserve(planned, store: store.url) else {
            return nil
        }
        defer { SearchReservations.shared.release(reservation) }
        var remaining = reserved
        guard let run = try store.beginSearch(series: reserved.contract.series, plan: { running in
            guard let free = try SearchReservations.excluding(running, from: reserved) else { return nil }
            remaining = free
            return RunRecord(profileName: profileName, contract: free.contract,
                             execution: .init(configuration: free, addOns: addOns))
        }) else { return nil }
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { (control?.elapsed(since: started) ?? started.duration(to: clock.now)).inSeconds }
        let store = store
        let buffer = WriteBuffer<Delivery>(
            policy: saving, group: Self.joinedAdjacent,
            record: { delivery in
                try store.record(delivery.batch, packages: delivery.packages, run: run.id)
                return delivery.batch.edges
            }, saved: saved)
        do {
            try await buffer.drive(control: control, pauseSaved: pauseSaved) {
                try await EulerCore.forEachBatch(remaining, addOns: addOns, control: control) { batch in
                    try buffer.add(Delivery(batch))
                    try await computed(batch)
                }
                try Task.checkCancellation()
            }
        } catch {
            return try store.complete(run, seconds: seconds(), failure: error)
        }
        return try store.complete(run, seconds: seconds(), failure: nil)
    }

    /// Gelieferter Batch mit den Paketzeiten der Batches, aus denen er vereinigt ist
    /// (Experiment Paketzeiten).
    struct Delivery: Sendable {
        var batch: EulerCore.Batch
        var packages: [SQLiteStore.PackageTime]

        init(_ batch: EulerCore.Batch) {
            self.batch = batch
            packages = [.init(edges: batch.edges, seconds: batch.elapsed.inSeconds, bricks: batch.bricks.count)]
        }
    }

    /// Ordnet Lieferungen aufsteigend und vereinigt direkt benachbarte, unabhängig von ihren Paketen.
    /// Weniger Schreibvorgänge; die Grenzen der Ablage hängen nicht von der Paketgröße ab, die
    /// Paketzeiten bleiben einzeln erhalten.
    static func joinedAdjacent(_ deliveries: [Delivery]) -> [Delivery] {
        var groups: [Delivery] = []
        for delivery in deliveries.sorted(by: { $0.batch.edges.lowerBound < $1.batch.edges.lowerBound }) {
            if let last = groups.last, last.batch.edges.upperBound + 1 == delivery.batch.edges.lowerBound {
                groups[groups.count - 1].batch = last.batch.joined(with: delivery.batch)
                groups[groups.count - 1].packages += delivery.packages
            } else {
                groups.append(delivery)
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
/// Lücke für den nächsten Lauf. Die Reservierung gilt im Prozess; gegen laufende Suchläufe
/// anderer Prozesse, z. B. CLI und GUI zugleich, schützt `SQLiteStore.beginSearch`.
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
    /// - Returns: Konfiguration der übrigen Bereiche; nil, wenn nichts übrig ist.
    static func excluding(_ reserved: [ClosedRange<Edge>],
                                  from configuration: EulerCore.Configuration) throws -> EulerCore.Configuration? {
        let pieces = configuration.selection.flatMap { wanted in
            reserved.compactMap { range -> ClosedRange<Edge>? in
                let lower = Swift.max(wanted.lowerBound, range.lowerBound)
                let upper = Swift.min(wanted.upperBound, range.upperBound)
                return lower <= upper ? lower...upper : nil
            }
        }
        guard !pieces.isEmpty else { return configuration }
        return try configuration.remaining(after: Coverage(pieces))
    }
}
