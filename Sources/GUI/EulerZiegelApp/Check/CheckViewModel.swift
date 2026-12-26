import Foundation
import Observation
import Synchronization
import EulerZiegelCore

/// Abweichender Prüfbereich für die Ergebnistabelle.
struct CheckRow: Identifiable, Equatable, Sendable {
    let check: EulerCore.Check
    var id: Edge { check.edges.lowerBound }
}

/// Threadsicherer Eingang eines Prüflaufs, wie `ScanInbox` beim Scan.
///
/// Der Core zählt ein Teilstück erst nach der Lieferung als erledigt. Lieferte jeder Batch und
/// jedes Prüfergebnis direkt auf den MainActor, stauten sich bei vielen kurzen Teilstücken die
/// Lieferungen, während der Haupt-Thread zeichnet; eine Pause wartete dann auf diesen Rückstau.
/// Der Eingang nimmt sofort an, `CheckViewModel.drainInbox` übernimmt gebündelt.
final class CheckInbox: Sendable {
    /// Gesammelte, noch nicht übernommene Lieferungen.
    struct Contents {
        /// Untergrenzen der Prüfpakete, aus denen Batches eingetroffen sind.
        var started: [Edge] = []
        var bricks = 0
        var triplets: Int?
        var statistics: EulerCore.FilterStatistics?
        /// Kantenkombinationen der Bereiche mit Filterstatistik.
        var combinations = 0.0
        /// Prüfergebnisse in Eingangsreihenfolge.
        var checks: [EulerCore.Check] = []
    }

    private let contents = Mutex(Contents())
    private let configuration: EulerCore.Configuration

    /// - Parameter configuration: Konfiguration des Prüfers; bestimmt Pakete und Untergrenze.
    init(configuration: EulerCore.Configuration) {
        self.configuration = configuration
    }

    /// Nimmt einen berechneten Batch an.
    func deliver(_ batch: EulerCore.Batch) {
        let package = configuration.package(containing: batch.edges.lowerBound)
        let combinations = batch.filterStatistics == nil ? 0
            : FilterStatisticsText.combinations(in: batch.edges, minimum: configuration.edges.lowerBound)
        contents.withLock { contents in
            if let package { contents.started.append(package.lowerBound) }
            contents.bricks += batch.bricks.count
            if let count = batch.tripletCount { contents.triplets = (contents.triplets ?? 0) + count }
            if let statistics = batch.filterStatistics {
                contents.statistics = (contents.statistics ?? .init()) + statistics
                contents.combinations += combinations
            }
        }
    }

    /// Nimmt ein Prüfergebnis an.
    func deliver(_ check: EulerCore.Check) {
        contents.withLock { $0.checks.append(check) }
    }

    /// Gibt alles Gesammelte ab und leert den Eingang.
    func take() -> Contents {
        contents.withLock { contents in
            defer { contents = Contents() }
            return contents
        }
    }
}

/// Zustand und Ablauf eines Prüflaufs aus der Ansicht „Reihen“ (wie `--check`).
///
/// Profilname, Notiz, Suchweg (hier der Prüfweg), Priorität und Add-ons teilt der Prüflauf mit
/// dem Profil des Scans im selben Fenster; Änderungen wirken in beiden Laufarten. Worker,
/// Paketgröße und Zeitbudget führt der Prüfer eigenständig. Reihe, Recheck und Einschränkung sind
/// Sitzungszustand. `StoredCheck` bestimmt die Bereiche und legt die Ergebnisse ab.
@MainActor
@Observable
final class CheckViewModel {
    /// Profil des Fensters; Quelle der gemeinsamen Werte beider Laufarten.
    private let scan: ScanViewModel
    /// Eigene Ausführungswerte des Prüflaufs: Worker, Paketgröße und Zeitbudget.
    private var checkRun = RunProfile.Run()

    /// Prüfverfahren und Ausführungsparameter; Bereiche und Untergrenze kommen von der Reihe.
    ///
    /// Liest und schreibt die gemeinsamen Werte im Profil des Scans, Worker, Paketgröße und
    /// Zeitbudget im eigenen Lauf des Prüfers.
    var profile: RunProfile {
        get {
            var profile = scan.profile
            profile.run = checkRun
            profile.run.priority = scan.profile.run.priority
            return profile
        }
        set {
            // Nur Geändertes schreiben, damit der Scan keine unnötigen Aktualisierungen erhält.
            var shared = scan.profile
            shared.name = newValue.name
            shared.note = newValue.note
            shared.search = newValue.search
            shared.addOns = newValue.addOns
            shared.run.priority = newValue.run.priority
            if shared != scan.profile { scan.profile = shared }
            if checkRun != newValue.run { checkRun = newValue.run }
        }
    }
    var automaticTuning = true
    /// Auch Bereiche prüfen, die dieses Verfahren bereits bestanden hat (`--recheck`).
    var recheck = false
    /// Bereiche größter Kanten, auf die die Prüfung zugeschnitten wird. Leer bedeutet die ganze Abdeckung.
    var within: [RunProfile.EdgeRange] = []
    /// Abgelegte Bereiche der Reihe, unabhängig vom gewählten Prüfer.
    private(set) var storedRanges: [ClosedRange<Edge>] = []

    /// Aktualisiert die Zählgrundlage des Editors zusammen mit dem Prüfplan.
    func setRecheck(_ enabled: Bool, series: SQLiteStore.Series, storage: StoreViewModel) {
        guard !isRunning, recheck != enabled else { return }
        recheck = enabled
        prepare(series: series, storage: storage)
    }

    /// Schaltet die Einschränkung ein (zunächst die ganze Abdeckung) oder aus.
    func restrictRanges(_ enabled: Bool) {
        guard enabled, let first = storedRanges.first, let last = storedRanges.last else {
            within = []
            return
        }
        within = [.init(start: first.lowerBound, end: last.upperBound)]
    }

    /// Übernimmt einen unterbrochenen Prüflauf: Profilname, Prüfverfahren, Worker, Paketgröße,
    /// Priorität und als Einschränkung seine geplanten Bereiche. Ohne Nachprüfung fallen die
    /// schon bestandenen Pakete heraus, die Prüfung rechnet nur den Rest. Eine unterbrochene
    /// Nachprüfung setzt sich so nicht fort; dafür „Bestandene Bereiche erneut prüfen“ einschalten.
    /// - Parameters:
    ///   - run: Prüflauf der geöffneten Datenbank.
    ///   - series: Vom Lauf geprüfte Reihe.
    ///   - storage: Geöffnete Ablage für die Vorbereitung.
    /// - Returns: Ob die Übernahme gelang; sonst nennt `errorMessage` den Grund.
    @discardableResult
    func continueRun(_ run: SearchRun, series: SQLiteStore.Series, storage: StoreViewModel) -> Bool {
        guard !isRunning else { return false }
        guard let known = EulerCore.Path.all.first(where: { $0.id == run.contract.path }) else {
            planningError = String(localized: "Suchweg \(run.contract.path) der Reihe ist in dieser Version unbekannt.")
            return false
        }
        var profile = profile
        profile.name = run.profileName
        profile.search = .init(algorithm: known.algorithm, mode: known.mode, options: run.contract.options,
                               minEdge: series.lowerEdge)
        if let execution = run.execution {
            profile.run.workers = execution.workers
            profile.run.rangeSize = execution.rangeSize
            if let priority = execution.priority { profile.run.priority = priority }
            automaticTuning = false
        }
        self.profile = profile
        recheck = false
        within = (run.execution?.selection ?? []).map { .init(start: $0.lowerBound, end: $0.upperBound) }
        runError = nil
        prepare(series: series, storage: storage)
        return true
    }

    /// Eingang des laufenden Prüflaufs; `drainInbox` übernimmt ihn in die Anzeige.
    @ObservationIgnored private var inbox: CheckInbox?
    /// Takt der gebündelten Übernahme während des Laufs.
    @ObservationIgnored private var timer: Timer?
    /// Je Übernahme fortgeschrieben, im Takt der Laufanzeige als `filterStatistics` veröffentlicht.
    @ObservationIgnored private var collectedStatistics: EulerCore.FilterStatistics?
    @ObservationIgnored private var collectedCombinations: Double?
    /// Sicherungsstand wie `collectedStatistics`: je Übernahme und Sicherung fortgeschrieben, im Takt
    /// der Laufanzeige als `saveStatus` veröffentlicht. Sonst pendelte „offene Kanten“ alle 0,1 s
    /// zwischen 0 und N; nach dem Lauf erscheint jede Sicherung sofort.
    @ObservationIgnored private var collectedSaveStatus: SaveStatus?

    /// Angefangene Prüfpakete zählen auch zwischen zwei Teillieferungen als aktiv.
    private var pending: Set<Edge> = []

    func activeCount(_ snapshot: EulerCore.Progress.Snapshot?) -> Int {
        guard isRunning else { return 0 }
        return pending.union(snapshot?.activeRanges ?? []).count
    }

    /// Vorbereiteter Prüflauf zur aktuellen Einstellung; nil bei Fehler.
    private(set) var plan: StoredCheck?
    /// Fehler bei Vorbereitung oder Lauf.
    var errorMessage: String? { runError ?? planningError }
    private var runError: String?
    private var planningError: String?
    private(set) var isRunning = false {
        didSet {
            activity.hold(isRunning)
            if !isRunning, collectedSaveStatus != saveStatus { saveStatus = collectedSaveStatus }
        }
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
    /// Kantenkombinationen der Bereiche, aus denen `filterStatistics` stammt; Bezug für deren Anteile.
    private(set) var searchedCombinations: Double?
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
    /// Zuletzt gelesene Momentaufnahme des laufenden Prüflaufs.
    @ObservationIgnored private var lastSnapshot: EulerCore.Progress.Snapshot?

    /// Momentaufnahme für die Anzeige. Ist der Arbeitsstand gerade belegt, gilt die zuletzt
    /// gelesene; sonst fielen Laufzeitanalyse und Phasen bei kleinen Paketen immer wieder weg.
    func displayedSnapshot() -> EulerCore.Progress.Snapshot? {
        guard isRunning else { return phaseProgress }
        if let snapshot = progress?.snapshotIfAvailable() { lastSnapshot = snapshot }
        return lastSnapshot
    }
    /// Einstellungen, mit denen der laufende oder letzte Prüflauf gestartet wurde.
    private(set) var runSettings: RunSettings?
    /// Laufende Aufgabe; Tests warten darauf.
    private(set) var task: Task<Void, Never>?

    /// - Parameter scan: Scan des Fensters, dessen Profil der Prüflauf teilt.
    init(scan: ScanViewModel) {
        self.scan = scan
    }

    private struct Inputs: Equatable, Sendable {
        var profile: RunProfile
        let automaticTuning: Bool
        let recheck: Bool
        var within: [RunProfile.EdgeRange]
    }

    private var inputs: Inputs {
        Inputs(profile: profile, automaticTuning: automaticTuning,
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
            planningError = String(localized: "Keine Datenbank geöffnet.")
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
        let search = input.profile.search
        // Während der Eingabe darf der Anfang vorübergehend über dem Ende liegen.
        let upper = series.upperEdge ?? series.lowerEdge
        var selection: [ClosedRange<Edge>] = []
        var previousEnd = series.lowerEdge - 1
        for range in input.within {
            guard range.start > previousEnd, range.start <= range.end, range.end <= upper else {
                throw ProfileError(message: String(localized: "Kanten von \(series.lowerEdge) bis \(upper) aufsteigend und ohne Überschneidungen eingeben."))
            }
            selection.append(range.start...range.end)
            previousEnd = range.end
        }
        var run = input.profile.run
        let checker = try EulerCore.Configuration(
            from: series.lowerEdge, to: series.upperEdge ?? series.lowerEdge,
            algorithm: search.algorithm, mode: search.mode, options: search.options,
            workers: input.automaticTuning ? 1 : run.workers,
            rangeSize: input.automaticTuning ? EulerCore.Configuration.defaultRangeSize : run.rangeSize,
            priority: run.priority)
        var plan = try StoredCheck(store: database, reference: series.name, checker: checker,
                                   recheck: input.recheck, within: selection.isEmpty ? nil : selection)
        try Task.checkCancellation()
        if input.automaticTuning {
            let limit = plan.configuration.flatMap { PackageTuning.limit(for: $0) }
            run.tune(for: plan.ranges, processors: PackageTuning.processors(for: run.priority), limit: limit)
            try plan.adjustParallelism(workers: run.workers, rangeSize: run.rangeSize)
            input.profile.run = run
        }
        return (plan, storedRanges, input)
    }

    /// Startet den vorbereiteten Prüflauf; die Ablage ist währenddessen für andere Läufe gesperrt.
    /// - Parameter storage: Geöffnete Ablage; wird nach dem Lauf neu gelesen.
    func run(storage: StoreViewModel) {
        guard !isRunning, !storage.isSaving, !storage.isLoading,
              preparedInputs == inputs, let plan, plan.store === storage.store, let configuration = plan.configuration else { return }
        total = plan.packageCount
        pending.removeAll()
        brickCount = 0
        tripletCount = nil
        filterStatistics = nil
        searchedCombinations = nil
        collectedStatistics = nil
        collectedCombinations = nil
        checkedCount = 0
        collectedSaveStatus = SaveStatus()
        saveStatus = collectedSaveStatus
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
        lastSnapshot = nil
        runSettings = RunSettings(configuration: configuration, addOns: profile.addOns)
        let inbox = CheckInbox(configuration: configuration)
        self.inbox = inbox
        let control = EulerCore.RunControl { [weak self] in
            await self?.drainInbox()
            await self?.publishStatistics()
        }
        self.control = control
        let started = ContinuousClock.now
        startedAt = started
        timer?.invalidate()
        var lastPublished = started
        timer = Timer.scheduledTimer(withTimeInterval: DisplayCadence.intake.inSeconds, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.drainInbox()
                // Die Filterstatistik folgt dem ruhigeren Takt der Laufanzeige (`DisplayCadence`).
                if lastPublished.duration(to: .now) >= DisplayCadence.activity {
                    self.publishStatistics()
                    lastPublished = .now
                }
            }
        }
        task = Task { [weak self] in
            // Der Core rechnet mit der gewählten Priorität; dieser Task bereitet nur vor und legt ab.
            let worker = Task.detached(priority: configuration.priority.taskPriority) { [weak self] in
                let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
                // Ohne Wechsel auf den MainActor: Der Core zählt das Teilstück sofort als geliefert.
                try await plan.run(profileName: profile.name, addOns: addOns, control: control, onBatch: { batch in
                    inbox.deliver(batch)
                }, saved: { [weak self] ranges in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.collectedSaveStatus?.saved(ranges)
                        if !self.isRunning { self.saveStatus = self.collectedSaveStatus }
                    }
                }) { check in
                    inbox.deliver(check)
                }
            }
            // Das Zeitbudget endet wie Stop; bestätigte Pausen zählen nicht.
            let budget = Task { () -> Bool in
                guard let limit = profile.run.timeLimit,
                      await TimeBudget.wait(seconds: limit, control: control) else { return false }
                worker.cancel()
                return true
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
            budget.cancel()
            let budgetReached = await budget.value
            await self?.finish(failure: failure, budgetReached: budgetReached,
                               elapsed: control.elapsed(since: started), series: plan.series, storage: storage)
        }
    }

    /// Bricht den laufenden Prüflauf ab; vollständig geprüfte Bereiche bleiben abgelegt.
    func stop() {
        task?.cancel()
    }

    /// Veröffentlicht Filterstatistik und Sicherungsstand im Takt der Laufanzeige, aber nur bei einer Änderung.
    private func publishStatistics() {
        if collectedSaveStatus != saveStatus { saveStatus = collectedSaveStatus }
        if collectedStatistics != filterStatistics { filterStatistics = collectedStatistics }
        if collectedCombinations != searchedCombinations { searchedCombinations = collectedCombinations }
    }

    /// Übernimmt die gesammelten Lieferungen gebündelt: zuerst die Batches, dann die Prüfergebnisse,
    /// damit ein im selben Zug fertiges Paket nicht als aktiv stehen bleibt.
    private func drainInbox() {
        guard let inbox else { return }
        let contents = inbox.take()
        pending.formUnion(contents.started)
        brickCount += contents.bricks
        if let count = contents.triplets { tripletCount = (tripletCount ?? 0) + count }
        if let statistics = contents.statistics {
            collectedStatistics = (collectedStatistics ?? EulerCore.FilterStatistics()) + statistics
            collectedCombinations = (collectedCombinations ?? 0) + contents.combinations
        }
        guard !contents.checks.isEmpty else { return }
        var computed = 0
        for check in contents.checks {
            pending.remove(check.edges.lowerBound)
            computed += check.edges.count
            if check.isMatch {
                matchedCount += 1
            } else {
                mismatches.append(CheckRow(check: check))
            }
        }
        checkedCount += contents.checks.count
        collectedSaveStatus?.computed(computed)
    }

    private func finish(failure: (any Error)?, budgetReached: Bool, elapsed: Duration,
                        series: SQLiteStore.Series, storage: StoreViewModel) async {
        timer?.invalidate()
        timer = nil
        drainInbox()
        publishStatistics()
        inbox = nil
        self.elapsed = elapsed
        control = nil
        phaseProgress = progress?.snapshot()
        if let failure {
            if failure is CancellationError, budgetReached {
                resultDescription = String(localized: "Zeitbudget erreicht – Prüfung unvollständig")
            } else if failure is CancellationError {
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

    /// Prüft die Laufsperre des Fensters unmittelbar vor dem Start; jedes Fenster rechnet für sich.
    @MainActor
    func start(scan: ScanViewModel, storage: StoreViewModel) {
        guard !scan.isScanning, !storage.isSaving, !storage.isLoading else { return }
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
