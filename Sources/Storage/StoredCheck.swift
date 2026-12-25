import EulerZiegelCore
import Foundation

/// Gemeinsamer Ablauf eines Prüflaufs für CLI und GUI.
///
/// Ein Prüfverfahren rechnet die Abdeckung einer Reihe nach und vergleicht je eigenem Paket
/// mit dem Bestand; die Grenzen eines Prüfergebnisses hängen nicht von den abgelegten Bereichen ab.
/// Gesichert wird gebündelt über einen `WriteBuffer` und nur das Ergebnis (`checks`,
/// `check_differences`); die Funde des Prüfverfahrens selbst nicht. Geprüft werden Kanten ohne
/// aktuellen Erfolg desselben Verfahrens mit denselben Optionen; mit `recheck` die ganze
/// Abdeckung, z. B. für Wiederholungsmessungen.
struct StoredCheck {
    /// Ablage mit der geprüften Reihe.
    let store: SQLiteStore
    /// Geprüfte Reihe.
    let series: SQLiteStore.Series
    /// Für den Prüfer anstehende Bereiche vor der manuellen Einschränkung.
    let candidates: [ClosedRange<Edge>]
    /// Bereiche, die dieser Lauf prüft: Kandidaten geschnitten mit der Einschränkung, aufsteigend.
    let ranges: [ClosedRange<Edge>]
    /// Konfiguration des Prüfverfahrens; nil, wenn nichts zu prüfen ist.
    private(set) var configuration: EulerCore.Configuration?
    /// Ob Prüfverfahren und Reihe übereinstimmen (keine unabhängige Prüfung).
    let isSelfCheck: Bool

    /// Bestimmt Reihe, ungeprüfte Bereiche und die Prüfkonfiguration.
    /// - Parameters:
    ///   - store: Geöffnete Ablage.
    ///   - reference: Kennung (`series.id`) oder Name der Reihe.
    ///   - checker: Prüfverfahren mit Workerzahl und Bereichsgröße der Batches; seine Untergrenze
    ///     muss der Reihe entsprechen.
    ///   - recheck: Auch Bereiche prüfen, die dieses Verfahren bereits bestanden haben.
    ///   - within: Aufsteigende Bereiche größter Kanten, auf die die Prüfung beschränkt wird.
    ///     nil prüft alle Kandidaten.
    /// - Throws: `EulerCore.StoreError` bei unbekannter Reihe oder abweichender Untergrenze.
    init(store: SQLiteStore, reference: String, checker: EulerCore.Configuration, recheck: Bool = false,
         within: [ClosedRange<Edge>]? = nil) throws {
        guard let series = try store.series(reference) else {
            throw EulerCore.StoreError.inconsistent(String(localized: "unbekannte Reihe \(reference)"))
        }
        guard checker.edges.lowerBound == series.lowerEdge else {
            throw EulerCore.StoreError.incompatibleContract(
                stored: series.name, requested: String(localized: "Prüfung ab \(checker.edges.lowerBound) (Untergrenze der Reihe: \(series.lowerEdge))"))
        }
        self.store = store
        self.series = series
        isSelfCheck = checker.contract.series == series.name
        // Angrenzende Bereiche verschiedener Läufe zusammenfassen, damit Prüfpakete über ihre Grenzen reichen.
        let candidates = Self.joined(recheck ? try store.ranges(series: series.name).map(\.edges)
                                             : try store.uncheckedRanges(series: series.name, checker: checker.contract))
        self.candidates = candidates
        ranges = within.map { Self.intersection(candidates, $0) } ?? candidates
        guard let last = ranges.last else {
            configuration = nil
            return
        }
        configuration = try EulerCore.Configuration(
            from: series.lowerEdge, to: last.upperBound, algorithm: checker.algorithm, mode: checker.mode,
            options: checker.options, workers: checker.workers, rangeSize: checker.rangeSize,
            priority: checker.priority, selection: ranges)
    }

    /// Zu prüfende Kanten.
    var edgeCount: Int { ranges.reduce(0) { $0 + $1.count } }

    /// Prüfpakete des Laufs; je Paket entsteht ein Prüfergebnis.
    var packageCount: Int {
        guard let size = configuration?.rangeSize else { return 0 }
        return ranges.reduce(0) { $0 + EulerCore.Configuration.packageCount(in: $1, size: size) }
    }

    /// Stimmt die Paketverteilung auf die bereits gelesene Auswahl ab.
    mutating func adjustParallelism(workers: Int, rangeSize: Int) throws {
        guard let current = configuration else { return }
        configuration = try EulerCore.Configuration(
            from: current.edges.lowerBound, to: current.edges.upperBound, algorithm: current.algorithm,
            mode: current.mode, options: current.options, workers: workers, rangeSize: rangeSize,
            priority: current.priority, selection: ranges)
    }

    /// Prüft die Bereiche und vergleicht je Paket des Prüfers, sobald alle seine Batches
    /// vorliegen. Das Ergebnis wird gebündelt gesichert; seine Dauer ist die Summe der
    /// Batch-Rechenzeiten.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `configuration` passen.
    ///   - onBatch: Meldet berechnete Batches für die laufende Anzeige.
    ///   - control: Optionale Pausensteuerung des Laufs.
    ///   - saving: Frist und Obergrenze des Schreibpuffers.
    ///   - saved: Meldet die Bereiche jedes Schreibvorgangs.
    ///   - pauseSaved: Meldet in einer bestätigten Pause, dass alles Empfangene gesichert ist.
    ///   - deliver: Erhält jedes berechnete Prüfergebnis nach der Übergabe an den Schreibpuffer;
    ///     `saved` kann dieses Ergebnis schon vorher melden.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts zu prüfen war.
    /// - Throws: Such-, Abbruch- oder Schreibfehler, gegebenenfalls zusammen mit einem Abschlussfehler.
    ///   Nur vollständig berechnete Bereiche werden gesichert, nach Stop oder Fehler alle davon.
    @discardableResult
    func run(profileName: String, addOns: EulerCore.AddOns, control: EulerCore.RunControl? = nil,
             onBatch: ((EulerCore.Batch) async -> Void)? = nil,
             saving: SavePolicy = .init(), saved: @escaping @Sendable ([ClosedRange<Edge>]) -> Void = { _ in },
             pauseSaved: @escaping @Sendable () -> Void = {},
             deliver: (EulerCore.Check) async throws -> Void) async throws -> SearchRun? {
        guard let configuration else { return nil }
        let run = SearchRun(profileName: profileName, contract: configuration.contract, checkedSeries: series.name,
                                 execution: .init(configuration: configuration, addOns: addOns))
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { (control?.elapsed(since: started) ?? started.duration(to: clock.now)).inSeconds }
        // Teilergebnisse je Paket (Untergrenze); Batches kommen ungeordnet und können Teile eines Pakets sein.
        var pending: [Edge: (covered: Int, bricks: [Brick], elapsed: Duration)] = [:]
        let store = store
        let buffer = WriteBuffer<(check: EulerCore.Check, elapsed: Duration)>(
            policy: saving,
            record: { item in
                try store.record(item.check, run: run.id, elapsed: item.elapsed)
                return item.check.edges
            }, saved: saved)
        do {
            try await buffer.drive(control: control, pauseSaved: pauseSaved) {
                try await EulerCore.forEachBatch(configuration, addOns: addOns, control: control) { batch in
                    await onBatch?(batch)
                    let range = configuration.package(containing: batch.edges.lowerBound) ?? batch.edges
                    var part = pending[range.lowerBound] ?? (0, [], .zero)
                    part.covered += batch.edges.count
                    part.bricks += batch.bricks
                    part.elapsed += batch.elapsed
                    guard part.covered == range.count else {
                        pending[range.lowerBound] = part
                        return
                    }
                    pending[range.lowerBound] = nil
                    let stored = try store.storedBricks(series: series.name, in: range)
                    let check = EulerCore.Check(edges: range, stored: stored, found: part.bricks)
                    try buffer.add((check, part.elapsed))
                    try await deliver(check)
                }
                try Task.checkCancellation()
            }
        } catch {
            return try store.complete(run, seconds: seconds(), failure: error)
        }
        return try store.complete(run, seconds: seconds(), failure: nil)
    }

    /// Sortiert Bereiche und vereinigt angrenzende.
    static func joined(_ ranges: [ClosedRange<Edge>]) -> [ClosedRange<Edge>] {
        var result: [ClosedRange<Edge>] = []
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = result.last, last.upperBound + 1 == range.lowerBound {
                result[result.count - 1] = last.lowerBound...range.upperBound
            } else {
                result.append(range)
            }
        }
        return result
    }

    /// Schnitt zweier Listen aufsteigender, disjunkter Bereiche.
    static func intersection(_ ranges: [ClosedRange<Edge>], _ other: [ClosedRange<Edge>]) -> [ClosedRange<Edge>] {
        other.flatMap { limit in
            ranges.compactMap { range in
                range.overlaps(limit) ? max(range.lowerBound, limit.lowerBound)...min(range.upperBound, limit.upperBound) : nil
            }
        }.sorted { $0.lowerBound < $1.lowerBound }
    }
}
