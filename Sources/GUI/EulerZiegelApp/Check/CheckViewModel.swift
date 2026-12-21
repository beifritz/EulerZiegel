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
    var errorMessage: String? { runError ?? planningError }
    private var runError: String?
    private var planningError: String?
    private(set) var isRunning = false {
        didSet { activity.hold(isRunning) }
    }
    @ObservationIgnored private let activity = RunActivity()
    /// Sicherungsstand der laufenden oder letzten Prüfung.
    private(set) var saveStatus: SaveStatus?
    private(set) var total = 0
    private(set) var checkedCount = 0
    private(set) var matchedCount = 0
    private(set) var mismatches: [CheckRow] = []
    var selection: CheckRow.ID?
    private(set) var brickCount = 0
    private(set) var tripletCount: Int?
    private(set) var filterStatistics: EulerCore.FilterStatistics?
    private(set) var control: EulerCore.RunControl?
    private(set) var startedAt: ContinuousClock.Instant?
    var displayedElapsed: Duration? {
        if isRunning, let startedAt, let control { return control.elapsed(since: startedAt) }
        return elapsed
    }
    /// Aktive Dauer des letzten Laufs.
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

    private struct Inputs: Equatable, Sendable {
        var profile: RunProfile
        let automaticTuning: Bool
        let tuning: PackageTuning
        let recheck: Bool
        var within: [RunProfile.EdgeRange]
    }

    private var inputs: Inputs {
        Inputs(profile: profile, automaticTuning: automaticTuning, tuning: calibration.tuning,
               recheck: recheck, within: within)
    }

    private var preparedInputs: Inputs?
    private var revision = 0
    private var needsRanges = true
    private(set) var preparation: Task<Void, Never>?

    /// Nur die neueste Auswahl derselben Datenbank darf den Prüfstart freigeben.
    func prepare(series: SQLiteStore.Series, storage: StoreViewModel, reloadRanges: Bool = false) {
        guard !isRunning else { return }
        if !reloadRanges, let plan, plan.series == series, plan.store === storage.store,
           preparedInputs == inputs { return }
        needsRanges = needsRanges || reloadRanges || storedRanges.isEmpty || plan?.series.id != series.id
        let refresh = needsRanges
        revision += 1
        preparation?.cancel()
        let revision = revision
        let input = inputs
        plan = nil
        guard let database = storage.store else {
            planningError = String(localized: "Keine Ablage geöffnet.")
            return
        }
        let previous = storedRanges
        preparation = Task { [weak self] in
            do {
                try Task.checkCancellation()
                let result = try await Self.buildPlan(database: database, series: series, input: input,
                                                      previous: previous, reloadRanges: refresh)
                guard let self, self.revision == revision, database === storage.store, self.inputs == input else { return }
                self.needsRanges = false
                self.storedRanges = result.ranges
                if self.within != result.input.within { self.within = result.input.within }
                if self.profile.run != result.input.profile.run { self.profile.run = result.input.profile.run }
                self.preparedInputs = result.input
                self.plan = result.plan
                self.planningError = nil
            } catch {
                guard let self, self.revision == revision, database === storage.store, self.inputs == input else { return }
                self.planningError = error.localizedDescription
            }
        }
    }

    /// Liest und plant außerhalb des MainActors, auch wenn gerade eine Transaktion läuft.
    @concurrent
    private nonisolated static func buildPlan(database: SQLiteStore, series: SQLiteStore.Series, input: Inputs,
                                              previous: [ClosedRange<Edge>], reloadRanges: Bool) async throws
        -> (plan: StoredCheck, ranges: [ClosedRange<Edge>], input: Inputs) {
        var input = input
        let storedRanges = reloadRanges || previous.isEmpty
            ? try database.ranges(series: series.name).map(\.edges) : previous
        try Task.checkCancellation()
        // Angefügte Bereiche verschieben keine bisherigen Nummern.
        if !storedRanges.starts(with: previous) { input.within = [] }
        let search = input.profile.search
        // Während der Eingabe darf der Anfang vorübergehend über dem Ende liegen.
        var selection: [ClosedRange<Edge>] = []
        var previousEnd = 0
        for range in input.within {
            guard range.start > previousEnd, range.start <= range.end, range.end <= storedRanges.count else {
                throw ProfileError(message: String(localized: "Bereichsnummern von 1 bis \(storedRanges.count) aufsteigend und ohne Überschneidungen eingeben."))
            }
            let first = storedRanges[range.start - 1]
            let last = storedRanges[range.end - 1]
            selection.append(first.lowerBound...last.upperBound)
            previousEnd = range.end
        }
        var run = input.profile.run
        let checker = try EulerCore.Configuration(
            from: series.lowerEdge, to: series.upperEdge ?? series.lowerEdge,
            algorithm: search.algorithm, mode: search.mode, options: search.options,
            workers: input.automaticTuning ? 1 : run.workers,
            rangeSize: input.automaticTuning ? EulerCore.Configuration.defaultRangeSize : run.rangeSize)
        var plan = try StoredCheck(store: database, reference: series.name, checker: checker,
                                   recheck: input.recheck, within: selection.isEmpty ? nil : selection)
        try Task.checkCancellation()
        if input.automaticTuning {
            let limit = plan.configuration.flatMap { input.tuning.limit(for: $0) }
            run.tune(for: plan.ranges, processors: ProcessInfo.processInfo.activeProcessorCount, limit: limit)
            if let largest = plan.ranges.map(\.count).max() {
                run.rangeSize = min(run.rangeSize, largest)
            }
            try plan.adjustParallelism(workers: run.workers, rangeSize: run.rangeSize)
            input.profile.run = run
        }
        return (plan, storedRanges, input)
    }

    /// Startet den vorbereiteten Prüflauf; die Ablage ist währenddessen für andere Läufe gesperrt.
    /// - Parameter storage: Geöffnete Ablage; wird nach dem Lauf neu gelesen.
    func run(storage: StoreViewModel) {
        guard !isRunning, !calibration.isMeasuring, !storage.isSaving, !storage.isLoading,
              preparedInputs == inputs, let plan, plan.store === storage.store, let configuration = plan.configuration else { return }
        total = plan.ranges.count
        pending.removeAll()
        brickCount = 0
        tripletCount = nil
        filterStatistics = nil
        checkedCount = 0
        saveStatus = SaveStatus()
        matchedCount = 0
        mismatches = []
        selection = nil
        elapsed = nil
        resultDescription = ""
        runError = nil
        isRunning = true
        storage.isSaving = true
        let profile = profile
        let progress = profile.collectsProgress ? EulerCore.Progress(configuration: configuration) : nil
        self.progress = progress
        phaseProgress = nil
        analysisTarget = calibration.tuning.seconds(for: configuration)
        progressPath = configuration.path
        let control = EulerCore.RunControl()
        self.control = control
        let started = ContinuousClock.now
        startedAt = started
        task = Task { [weak self] in
            let worker = Task.detached(priority: .userInitiated) { [weak self] in
                let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
                try await plan.run(profileName: profile.name, addOns: addOns, control: control, onBatch: { [weak self] batch in
                    await self?.accept(batch)
                }, saved: { [weak self] ranges in
                    Task { @MainActor [weak self] in self?.saveStatus?.saved(ranges) }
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
            await self?.finish(failure: failure, elapsed: control.elapsed(since: started), series: plan.series, storage: storage)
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
        saveStatus?.openEdges += check.edges.count
        if check.isMatch {
            matchedCount += 1
        } else {
            mismatches.append(CheckRow(check: check))
        }
    }

    private func finish(failure: (any Error)?, elapsed: Duration, series: SQLiteStore.Series,
                        storage: StoreViewModel) async {
        self.elapsed = elapsed
        control = nil
        phaseProgress = progress?.snapshot()
        if let failure {
            if failure is CancellationError {
                resultDescription = String(localized: "Prüfung abgebrochen – unvollständig")
            } else {
                runError = failure.localizedDescription
                resultDescription = String(localized: "Prüfung unvollständig")
            }
        }
        do {
            try await storage.reload()
        } catch {
            runError = runError ?? error.localizedDescription
        }
        isRunning = false
        // Neu vorbereiten, damit „Zu prüfen“ den neuen Prüfstand zeigt.
        if let current = storage.series.first(where: { $0.name == series.name }) {
            prepare(series: current, storage: storage, reloadRanges: true)
            await preparation?.value
        }
        storage.isSaving = false
        task = nil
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
            request.viewModel.run(storage: storage)
        }
    }
}
