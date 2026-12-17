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
/// Das Prüfverfahren (Suchweg, Optionen, Worker, Bereichsgröße, Add-ons) stammt aus einer Kopie
/// des Scan-Profils und ist im Sheet änderbar. Reihe, Recheck und Einschränkung sind
/// Sitzungszustand. `StoredCheck` bestimmt die Bereiche und legt die Ergebnisse ab.
@MainActor
@Observable
final class CheckViewModel {
    /// Prüfverfahren und Ausführungsparameter; Bereiche und Untergrenze kommen von der Reihe.
    var profile: RunProfile
    var automaticTuning = false
    /// Auch Bereiche prüfen, die dieses Verfahren bereits bestanden hat (`--recheck`).
    var recheck = false
    /// Einschränkung auf Bereiche größter Kanten; leer prüft alle abgelegten Bereiche.
    var within: [RunProfile.EdgeRange] = []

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
    /// Suchweg des laufenden oder letzten Prüflaufs (Phasennamen).
    private(set) var progressPath: EulerCore.Path?
    /// Laufende Aufgabe; Tests warten darauf.
    private(set) var task: Task<Void, Never>?

    /// - Parameter profile: Scan-Profil, dessen Suchweg und Ausführungsparameter den Prüfer vorbelegen.
    init(profile: RunProfile) {
        self.profile = profile
        if profile.run.workers < 1 { self.profile.run.workers = EulerCore.Configuration.defaultWorkers }
        if profile.run.rangeSize < 1 { self.profile.run.rangeSize = EulerCore.Configuration.defaultRangeSize }
    }

    /// Bestimmt zu prüfende und nur teilweise erfasste Bereiche für die aktuelle Einstellung.
    /// - Parameters:
    ///   - series: Geprüfte Reihe.
    ///   - storage: Geöffnete Ablage.
    func prepare(series: SQLiteStore.Series, storage: StoreViewModel) {
        guard !isRunning else { return }
        guard let database = storage.store else {
            plan = nil
            errorMessage = String(localized: "Keine Datenbank geöffnet.")
            return
        }
        do {
            func makePlan(workers: Int, size: Int) throws -> StoredCheck {
                let checker = try EulerCore.Configuration(
                    from: series.lowerEdge, to: series.upperEdge ?? series.lowerEdge,
                    algorithm: profile.search.algorithm, mode: profile.search.mode, options: profile.search.options,
                    workers: workers, rangeSize: size)
                return try StoredCheck(store: database, reference: series.name, checker: checker, recheck: recheck,
                                       within: within.isEmpty ? nil : within.map { $0.start...$0.end })
            }
            if automaticTuning {
                let pending = try makePlan(workers: 1, size: EulerCore.Configuration.defaultRangeSize)
                profile.run.tune(for: pending.ranges, processors: ProcessInfo.processInfo.activeProcessorCount)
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
        guard !isRunning, !storage.isSaving, let plan, let configuration = plan.configuration else { return }
        total = plan.ranges.count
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
        brickCount += batch.bricks.count
        if let count = batch.tripletCount { tripletCount = (tripletCount ?? 0) + count }
        if let statistics = batch.filterStatistics {
            filterStatistics = (filterStatistics ?? EulerCore.FilterStatistics()) + statistics
        }
    }

    private func accept(_ check: EulerCore.Check) {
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
