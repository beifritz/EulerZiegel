import Foundation
import Observation
import EulerZiegelCore

/// Abweichender Prüfbereich für die Ergebnistabelle.
struct CheckRow: Identifiable, Equatable, Sendable {
    let check: EulerCore.Check
    var id: Edge { check.edges.lowerBound }
}

/// Zustand und Ablauf eines Prüflaufs aus der Ansicht „Reihen“ (wie `--check`).
///
/// Suchweg, Optionen und Add-ons stammen aus dem Scan-Profil. Der Prüfer
/// stimmt Worker und Paketgröße eigenständig ab. Reihe, Recheck und Einschränkung sind
/// Sitzungszustand. `StoredCheck` bestimmt die Bereiche und legt die Ergebnisse ab.
@MainActor
@Observable
final class CheckViewModel {
    /// Prüfverfahren und Ausführungsparameter; Bereiche und Untergrenze kommen von der Reihe.
    let calibration: CalibrationSession
    var profile: RunProfile
    var automaticTuning = true
    /// Auch Bereiche prüfen, die dieses Verfahren bereits bestanden hat (`--recheck`).
    var recheck = false
    /// Einsbasierte Nummern der Bestandsbereiche in Kantenreihenfolge. Leer bedeutet alle.
    var within: [RunProfile.EdgeRange] = []
    /// Grenzen der abgeschlossenen Batches, unabhängig vom gewählten Prüfer.
    private(set) var storedRanges: [ClosedRange<Edge>] = []

    /// Aktualisiert die Zählgrundlage des Editors zusammen mit dem Prüfplan.
    func setRecheck(_ enabled: Bool, series: SQLiteStore.Series, storage: StoreViewModel) {
        guard !isRunning, recheck != enabled else { return }
        recheck = enabled
        prepare(series: series, storage: storage)
    }

    /// Ohne Filter zählen alle Nummern, sonst nur Kandidaten des aktuellen Prüfers.
    var editorCandidates: [ClosedRange<Edge>]? {
        recheck ? nil : (plan?.candidates ?? [])
    }

    func restrictRanges(_ enabled: Bool) {
        guard enabled, !storedRanges.isEmpty else {
            within = []
            return
        }
        within = [.init(start: 1, end: storedRanges.count)]
    }

    var storedSize: ClosedRange<Int>? {
        let sizes = storedRanges.map(\.count)
        guard let smallest = sizes.min(), let largest = sizes.max() else { return nil }
        return smallest...largest
    }

    /// Angefangene Bestandsbereiche zählen auch zwischen zwei Arbeitspaketen als aktiv.
    private var pending: Set<Edge> = []

    func activeCount(_ snapshot: EulerCore.Progress.Snapshot?) -> Int {
        guard isRunning, let plan else { return 0 }
        var active = pending
        for edge in snapshot?.activeRanges ?? [] {
            active.insert(plan.ranges[plan.rangeIndex(containing: edge)].lowerBound)
        }
        return active.count
    }

    /// Vorbereiteter Prüflauf zur aktuellen Einstellung; nil bei Fehler.
    private(set) var plan: StoredCheck?
    /// Fehler bei Vorbereitung oder Lauf.
    private(set) var errorMessage: String?
    private(set) var isRunning = false
    private(set) var total = 0
    private(set) var checkedCount = 0
    private(set) var matchedCount = 0
    private(set) var mismatches: [CheckRow] = []
    var selection: CheckRow.ID?
    private(set) var brickCount = 0
    private(set) var tripletCount: Int?
    private(set) var filterStatistics: EulerCore.FilterStatistics?
    private(set) var startedAt: ContinuousClock.Instant?
    /// Wanduhrdauer des letzten Laufs.
    private(set) var elapsed: Duration?
    /// Abschlusszeile des letzten Laufs, z. B. bei Abbruch.
    private(set) var resultDescription = ""
    /// Fortschritt der Batches; nil ohne Fortschritts-Add-on.
    private(set) var progress: EulerCore.Progress?
    /// Letzte Momentaufnahme nach dem Lauf; während des Laufs liest die Ansicht `progress`.
    private(set) var phaseProgress: EulerCore.Progress.Snapshot?
    /// Die beim Start gewählte Zielzeit bleibt für die Auswertung erhalten.
    private(set) var analysisTarget = 30
    /// Suchweg des laufenden oder letzten Prüflaufs (Phasennamen).
    private(set) var progressPath: EulerCore.Path?
    /// Laufende Aufgabe; Tests warten darauf.
    private(set) var task: Task<Void, Never>?

    /// - Parameter profile: Scan-Profil für Suchweg, Optionen und Add-ons.
    init(profile: RunProfile, calibration: CalibrationSession = CalibrationSession()) {
        self.calibration = calibration
        self.profile = profile
        self.profile.run = .init()
    }

    /// Übersetzt die Bereichsnummern in Kantengrenzen und bereitet die Prüfung vor.
    /// - Parameters:
    ///   - series: Geprüfte Reihe.
    ///   - storage: Geöffnete Ablage.
    ///   - reloadRanges: Liest nach einem Neuladen auch die aktuellen Bereichsgrenzen.
    func prepare(series: SQLiteStore.Series, storage: StoreViewModel, reloadRanges: Bool = false) {
        guard !isRunning else { return }
        guard let database = storage.store else {
            plan = nil
            errorMessage = String(localized: "Keine Datenbank geöffnet.")
            return
        }
        do {
            if reloadRanges || storedRanges.isEmpty || plan?.series.id != series.id {
                let updated = try database.ranges(series: series.name).map(\.edges)
                // Angefügte Bereiche verschieben keine bisherigen Nummern.
                if !updated.starts(with: storedRanges) { within = [] }
                storedRanges = updated
            }
            // Während der Eingabe darf der Anfang vorübergehend über dem Ende liegen.
            var selection: [ClosedRange<Edge>] = []
            var previous = 0
            for range in within {
                guard range.start > previous, range.start <= range.end, range.end <= storedRanges.count else {
                    throw ProfileError(message: String(localized: "Bereichsnummern von 1 bis \(storedRanges.count) aufsteigend und ohne Überschneidungen eingeben."))
                }
                let first = storedRanges[range.start - 1]
                let last = storedRanges[range.end - 1]
                selection.append(first.lowerBound...last.upperBound)
                previous = range.end
            }
            func makePlan(workers: Int, size: Int) throws -> StoredCheck {
                let checker = try EulerCore.Configuration(
                    from: series.lowerEdge, to: series.upperEdge ?? series.lowerEdge,
                    algorithm: profile.search.algorithm, mode: profile.search.mode, options: profile.search.options,
                    workers: workers, rangeSize: size)
                return try StoredCheck(store: database, reference: series.name, checker: checker, recheck: recheck,
                                       within: selection.isEmpty ? nil : selection)
            }
            if automaticTuning {
                let pending = try makePlan(workers: 1, size: EulerCore.Configuration.defaultRangeSize)
                var run = profile.run
                let limit = pending.configuration.flatMap { calibration.tuning.limit(for: $0) }
                run.tune(for: pending.ranges, processors: ProcessInfo.processInfo.activeProcessorCount, limit: limit)
                // Ein Paket darf keine Grenze zwischen zwei Bestandsbereichen überschreiten.
                if let largest = pending.ranges.map(\.count).max() {
                    run.rangeSize = min(run.rangeSize, largest)
                }
                if run != profile.run { profile.run = run }
            }
            plan = try makePlan(workers: profile.run.workers, size: profile.run.rangeSize)
            errorMessage = nil
        } catch {
            plan = nil
            errorMessage = error.localizedDescription
        }
    }

    /// Startet den vorbereiteten Prüflauf; die Ablage ist währenddessen für andere Läufe gesperrt.
    /// - Parameter storage: Geöffnete Ablage; wird nach dem Lauf neu gelesen.
    func run(storage: StoreViewModel) {
        guard !isRunning, !calibration.isMeasuring, !storage.isSaving, !storage.isLoading,
              let plan, plan.store === storage.store, let configuration = plan.configuration else { return }
        total = plan.ranges.count
        pending.removeAll()
        brickCount = 0
        tripletCount = nil
        filterStatistics = nil
        checkedCount = 0
        matchedCount = 0
        mismatches = []
        selection = nil
        elapsed = nil
        resultDescription = ""
        errorMessage = nil
        isRunning = true
        storage.isSaving = true
        let profile = profile
        let progress = profile.collectsProgress ? EulerCore.Progress(configuration: configuration) : nil
        self.progress = progress
        phaseProgress = nil
        analysisTarget = calibration.tuning.seconds(for: configuration)
        progressPath = configuration.path
        let started = ContinuousClock.now
        startedAt = started
        task = Task { [weak self] in
            let worker = Task.detached(priority: .userInitiated) { [weak self] in
                let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
                try await plan.run(profileName: profile.name, addOns: addOns, onBatch: { [weak self] batch in
                    await self?.accept(batch)
                }) { check in
                    await self?.accept(check)
                }
            }
            var failure: (any Error)?
            do {
                try await withTaskCancellationHandler {
                    _ = try await worker.value
                } onCancel: {
                    worker.cancel()
                }
            } catch {
                failure = error
            }
            await self?.finish(failure: failure, elapsed: started.duration(to: .now), series: plan.series, storage: storage)
        }
    }

    /// Bricht den laufenden Prüflauf ab; vollständig geprüfte Bereiche bleiben abgelegt.
    func stop() {
        task?.cancel()
    }

    private func accept(_ batch: EulerCore.Batch) {
        if let plan {
            pending.insert(plan.ranges[plan.rangeIndex(containing: batch.edges.lowerBound)].lowerBound)
        }
        brickCount += batch.bricks.count
        if let count = batch.tripletCount { tripletCount = (tripletCount ?? 0) + count }
        if let statistics = batch.filterStatistics {
            filterStatistics = (filterStatistics ?? EulerCore.FilterStatistics()) + statistics
        }
    }

    private func accept(_ check: EulerCore.Check) {
        pending.remove(check.edges.lowerBound)
        checkedCount += 1
        if check.isMatch {
            matchedCount += 1
        } else {
            mismatches.append(CheckRow(check: check))
        }
    }

    private func finish(failure: (any Error)?, elapsed: Duration, series: SQLiteStore.Series,
                        storage: StoreViewModel) async {
        self.elapsed = elapsed
        phaseProgress = progress?.snapshot()
        if let failure {
            if failure is CancellationError {
                resultDescription = String(localized: "Prüfung abgebrochen – unvollständig")
            } else {
                errorMessage = failure.localizedDescription
                resultDescription = String(localized: "Prüfung unvollständig")
            }
        }
        do {
            try await storage.reload()
        } catch {
            errorMessage = errorMessage ?? error.localizedDescription
        }
        storage.isSaving = false
        isRunning = false
        task = nil
        // Neu vorbereiten, damit „Zu prüfen“ den neuen Prüfstand zeigt.
        if let current = storage.series.first(where: { $0.name == series.name }) {
            let message = errorMessage
            prepare(series: current, storage: storage)
            errorMessage = message ?? errorMessage
        }
    }
}

/// Der Prüfauftrag lebt mit der geöffneten Datenbank und wird von allen Fenstern geteilt.
struct CheckRequest {
    let series: SQLiteStore.Series
    let viewModel: CheckViewModel
}

/// Nur die Ansicht des Arbeitsbereichs ist fensterlokal.
enum ScanMode {
    case scan, check

    /// Ein zweites Fenster kann zur laufenden Arbeit wechseln, aber nicht von ihr weg.
    @MainActor
    mutating func select(_ target: ScanMode, scan: ScanViewModel, storage: StoreViewModel,
                         series: SQLiteStore.Series? = nil) {
        switch target {
        case .scan:
            if storage.check?.viewModel.isRunning != true { self = .scan }
        case .check:
            if storage.selectCheck(series, scan: scan) { self = .check }
        }
    }

    /// Prüft die appweite Laufsperre unmittelbar vor dem Start in jedem Fenster.
    @MainActor
    func start(scan: ScanViewModel, storage: StoreViewModel) {
        guard !scan.isScanning, !scan.calibration.isMeasuring, !storage.isSaving, !storage.isLoading else { return }
        switch self {
        case .scan:
            if scan.storesResults {
                guard storage.store != nil else { return }
                scan.scan(store: storage)
            } else {
                scan.scan()
            }
        case .check:
            guard let request = storage.check else { return }
            request.viewModel.prepare(series: request.series, storage: storage)
            request.viewModel.run(storage: storage)
        }
    }
}
