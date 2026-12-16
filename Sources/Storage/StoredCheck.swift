import EulerZiegelCore
import Foundation

/// Gemeinsamer Ablauf eines Prüflaufs für CLI und GUI.
///
/// Ein Prüfverfahren rechnet die abgelegten Bereiche einer Reihe nach und vergleicht
/// je Bereich direkt mit dem Bestand. Abgelegt wird nur das Ergebnis (`checks`,
/// `check_differences`); die Funde des Prüfverfahrens selbst nicht. Geprüft werden
/// Bereiche ohne bestandene Prüfung durch dasselbe Verfahren mit denselben Optionen;
/// mit `recheck` alle abgelegten Bereiche, z. B. für Wiederholungsmessungen.
struct StoredCheck {
    /// Ablage mit der geprüften Reihe.
    let store: BrickStoreSQLite
    /// Geprüfte Reihe.
    let series: BrickStoreSQLite.Series
    /// Bereiche, die dieser Lauf prüft.
    let ranges: [ClosedRange<Edge>]
    /// Konfiguration des Prüfverfahrens; nil, wenn nichts zu prüfen ist.
    let configuration: BrickSearchConfiguration?
    /// Ob Prüfverfahren und Reihe übereinstimmen (keine unabhängige Prüfung).
    let isSelfCheck: Bool

    /// Bestimmt Reihe, ungeprüfte Bereiche und die Prüfkonfiguration.
    /// - Parameters:
    ///   - store: Geöffnete Ablage.
    ///   - reference: Kennung (`series.id`) oder Name der Reihe.
    ///   - checker: Prüfverfahren; seine Untergrenze muss der Reihe entsprechen.
    ///   - recheck: Auch Bereiche prüfen, die dieses Verfahren bereits bestanden haben.
    ///   - within: Bereiche größter Kanten, in denen geprüft wird; ein abgelegter Bereich muss
    ///     ganz in einem davon liegen. nil prüft alle abgelegten Bereiche.
    /// - Throws: `BrickSearchStoreError` bei unbekannter Reihe oder abweichender Untergrenze.
    init(store: BrickStoreSQLite, reference: String, checker: BrickSearchConfiguration, recheck: Bool = false,
         within: [ClosedRange<Edge>]? = nil) throws {
        guard let series = try store.series(reference) else {
            throw BrickSearchStoreError.inconsistent("unbekannte Reihe \(reference)")
        }
        guard checker.edges.lowerBound == series.lowerEdge else {
            throw BrickSearchStoreError.incompatibleContract(
                stored: series.name, requested: "Prüfung ab \(checker.edges.lowerBound) (Untergrenze der Reihe: \(series.lowerEdge))")
        }
        self.store = store
        self.series = series
        isSelfCheck = checker.contract.series == series.name
        let candidates = recheck ? try store.ranges(series: series.name).map(\.edges)
                                 : try store.uncheckedRanges(series: series.name, checker: checker.contract)
        ranges = candidates
            .filter { range in within?.contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } ?? true }
        guard let last = ranges.last, let longest = ranges.map(\.count).max() else {
            configuration = nil
            return
        }
        // Ein Batch je abgelegtem Bereich: Bereichsgröße = längster Bereich.
        configuration = try BrickSearchConfiguration(
            from: series.lowerEdge, to: last.upperBound, algorithm: checker.algorithm, mode: checker.mode,
            options: checker.options, workers: checker.workers, rangeSize: longest, selection: ranges)
    }

    /// Prüft die Bereiche und legt je Bereich das Ergebnis ab.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `configuration` passen.
    ///   - deliver: Erhält jedes abgelegte Prüfergebnis.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts zu prüfen war.
    /// - Throws: Such-, Abbruch- oder Schreibfehler; der Lauf ist dann bereits mit Status abgeschlossen.
    @discardableResult
    func run(profileName: String, addOns: BrickSearchAddOns,
             deliver: (BrickSearchCheck) async throws -> Void) async throws -> BrickSearchRun? {
        guard let configuration else { return nil }
        let run = BrickSearchRun(profileName: profileName, contract: configuration.contract, checkedSeries: series.name,
                                 execution: .init(configuration: configuration, addOns: addOns))
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double { started.duration(to: clock.now).inSeconds }
        do {
            for try await batch in EulerCore.batches(configuration, addOns: addOns) {
                let stored = try store.storedBricks(series: series.name, in: batch.edges)
                let check = BrickSearchCheck(edges: batch.edges, stored: stored, found: batch.bricks)
                try store.record(check, run: run.id, elapsed: batch.elapsed)
                try await deliver(check)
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
