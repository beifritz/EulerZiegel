import EulerZiegelCore
import Foundation

/// Gemeinsamer Ablauf eines Prüflaufs für CLI und GUI.
///
/// Ein Prüfverfahren rechnet die abgelegten Bereiche einer Reihe nach und vergleicht
/// je abgelegtem Bereich mit dem Bestand. Die Batches folgen der Bereichsgröße des Prüfers;
/// große abgelegte Bereiche werden zerlegt und nach dem letzten Batch verglichen. Gesichert
/// wird gebündelt über einen `WriteBuffer` und nur das Ergebnis (`checks`, `check_differences`); die Funde des Prüfverfahrens
/// selbst nicht. Geprüft werden
/// Bereiche ohne aktuellen Erfolg desselben Verfahrens mit denselben Optionen;
/// mit `recheck` alle abgelegten Bereiche, z. B. für Wiederholungsmessungen.
struct StoredCheck {
    /// Ablage mit der geprüften Reihe.
    let store: SQLiteStore
    /// Geprüfte Reihe.
    let series: SQLiteStore.Series
    /// Für den Prüfer anstehende Bereiche vor der manuellen Einschränkung.
    let candidates: [ClosedRange<Edge>]
    /// Abgelegte Bereiche, die dieser Lauf prüft, aufsteigend.
    let ranges: [ClosedRange<Edge>]
    /// Abgelegte Kandidaten, die die Einschränkung nur teilweise überdeckt; sie werden nicht geprüft.
    let partiallyCovered: [ClosedRange<Edge>]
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
    ///   - within: Bereiche größter Kanten, in denen geprüft wird; ein abgelegter Bereich muss
    ///     ganz in einem davon liegen. nil prüft alle abgelegten Bereiche.
    /// - Throws: `EulerCore.StoreError` bei unbekannter Reihe oder abweichender Untergrenze.
    init(store: SQLiteStore, reference: String, checker: EulerCore.Configuration, recheck: Bool = false,
         within: [ClosedRange<Edge>]? = nil) throws {
        guard let series = try store.series(reference) else {
            throw EulerCore.StoreError.inconsistent("unbekannte Reihe \(reference)")
        }
        guard checker.edges.lowerBound == series.lowerEdge else {
            throw EulerCore.StoreError.incompatibleContract(
                stored: series.name, requested: "Prüfung ab \(checker.edges.lowerBound) (Untergrenze der Reihe: \(series.lowerEdge))")
        }
        self.store = store
        self.series = series
        isSelfCheck = checker.contract.series == series.name
        candidates = (recheck ? try store.ranges(series: series.name).map(\.edges)
                                  : try store.uncheckedRanges(series: series.name, checker: checker.contract))
            .sorted { $0.lowerBound < $1.lowerBound }
        let selected = candidates.filter { range in
            within?.contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } ?? true
        }
        ranges = selected
        partiallyCovered = candidates.filter { range in
            !selected.contains(range) && (within?.contains { $0.overlaps(range) } ?? false)
        }
        guard let last = selected.last else {
            configuration = nil
            return
        }
        // Der Core zerlegt jeden ausgewählten Bereich einzeln; kein Batch überschreitet
        // die Grenze eines abgelegten Bereichs.
        configuration = try EulerCore.Configuration(
            from: series.lowerEdge, to: last.upperBound, algorithm: checker.algorithm, mode: checker.mode,
            options: checker.options, workers: checker.workers, rangeSize: checker.rangeSize, selection: ranges)
    }

    /// Stimmt die Paketverteilung auf die bereits gelesene Auswahl ab.
    mutating func adjustParallelism(workers: Int, rangeSize: Int) throws {
        guard let current = configuration else { return }
        configuration = try EulerCore.Configuration(
            from: current.edges.lowerBound, to: current.edges.upperBound, algorithm: current.algorithm,
            mode: current.mode, options: current.options, workers: workers, rangeSize: rangeSize, selection: ranges)
    }

    /// Prüft die Bereiche und vergleicht je abgelegtem Bereich, sobald alle seine Batches
    /// vorliegen. Das Ergebnis wird gebündelt gesichert; seine Dauer ist die Summe der
    /// Batch-Rechenzeiten.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `configuration` passen.
    ///   - onBatch: Meldet berechnete Batches für die laufende Anzeige.
    ///   - control: Optionale Pausensteuerung des Laufs.
    ///   - saving: Frist und Obergrenze des Schreibpuffers.
    ///   - saved: Meldet die Bereiche jedes Schreibvorgangs.
    ///   - deliver: Erhält jedes berechnete Prüfergebnis nach der Übergabe an den Schreibpuffer;
    ///     `saved` kann dieses Ergebnis schon vorher melden.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts zu prüfen war.
    /// - Throws: Such-, Abbruch- oder Schreibfehler, gegebenenfalls zusammen mit einem Abschlussfehler.
    ///   Nur vollständig berechnete Bereiche werden gesichert, nach Stop oder Fehler alle davon.
    @discardableResult
    func run(profileName: String, addOns: EulerCore.AddOns, control: EulerCore.RunControl? = nil,
             onBatch: ((EulerCore.Batch) async -> Void)? = nil,
             saving: SavePolicy = .init(), saved: @escaping @Sendable ([ClosedRange<Edge>]) -> Void = { _ in },
             deliver: (EulerCore.Check) async throws -> Void) async throws -> SearchRun? {
        guard let configuration else { return nil }
        let run = SearchRun(profileName: profileName, contract: configuration.contract, checkedSeries: series.name,
                                 execution: .init(configuration: configuration, addOns: addOns))
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { (control?.elapsed(since: started) ?? started.duration(to: clock.now)).inSeconds }
        // Teilergebnisse je abgelegtem Bereich (Index in `ranges`); Batches kommen ungeordnet.
        var pending: [Int: (covered: Int, bricks: [Brick], elapsed: Duration)] = [:]
        let store = store
        let buffer = WriteBuffer<(check: EulerCore.Check, elapsed: Duration)>(
            policy: saving,
            record: { item in
                try store.record(item.check, run: run.id, elapsed: item.elapsed)
                return item.check.edges
            }, saved: saved)
        do {
            try await buffer.drive(control: control) {
                try await EulerCore.forEachBatch(configuration, addOns: addOns, control: control) { batch in
                    await onBatch?(batch)
                    let index = rangeIndex(containing: batch.edges.lowerBound)
                    let range = ranges[index]
                    var part = pending[index] ?? (0, [], .zero)
                    part.covered += batch.edges.count
                    part.bricks += batch.bricks
                    part.elapsed += batch.elapsed
                    guard part.covered == range.count else {
                        pending[index] = part
                        return
                    }
                    pending[index] = nil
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

    /// Index des abgelegten Bereichs, der die Kante enthält (binäre Suche in `ranges`).
    func rangeIndex(containing edge: Edge) -> Int {
        var low = 0
        var high = ranges.count - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if ranges[middle].lowerBound <= edge { low = middle } else { high = middle - 1 }
        }
        return low
    }
}
