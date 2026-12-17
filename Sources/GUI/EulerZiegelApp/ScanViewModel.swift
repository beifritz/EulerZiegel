import Foundation
import EulerZiegelCore
import Observation

/// Tabellenzeile mit stabiler Identität aus den drei unveränderlichen Kanten.
struct BrickRow: Identifiable, Equatable, Sendable {
    let brick: Brick
    var id: Brick { brick }
    var a: Edge { brick.a }
    var b: Edge { brick.b }
    var c: Edge { brick.c }

    /// Exaktes Volumen; `Decimal`, weil das Kantenprodukt `Int` überschreiten kann.
    var volume: Decimal { Decimal(a) * Decimal(b) * Decimal(c) }
    /// Form, normiert auf die größte Kante; nur für positive Suchergebnisse.
    var relativeB: Double { Double(b) / Double(a) }
    var relativeC: Double { Double(c) / Double(a) }
    /// Näherungen zur Anzeige; keine Ganzzahligkeitsprüfung der Diagonalen.
    var faceDiagonalAB: Double { hypot(Double(a), Double(b)) }
    var faceDiagonalAC: Double { hypot(Double(a), Double(c)) }
    var faceDiagonalBC: Double { hypot(Double(b), Double(c)) }
    var spaceDiagonal: Double { hypot(faceDiagonalAB, Double(c)) }
}

/// Begrenzter Ausschnitt der insgesamt gefilterten und sortierten Ergebnisse.
struct ResultPage {
    static let pageSize = 1_000

    let index: Int
    let pageCount: Int
    let range: Range<Int>

    /// Ermittelt eine gültige Seite für eine nichtnegative Anzahl.
    /// - Parameters:
    ///   - count: Anzahl der sichtbaren Ergebnisse.
    ///   - requestedIndex: Gewünschter nullbasierter Seitenindex.
    init(count: Int, requestedIndex: Int) {
        precondition(count >= 0)
        pageCount = count == 0 ? 1 : (count - 1) / Self.pageSize + 1
        index = min(max(0, requestedIndex), pageCount - 1)
        let start = index * Self.pageSize
        range = start..<(start + min(Self.pageSize, count - start))
    }
}

/// Arbeitsweise des Scans: neue Bereiche suchen oder abgelegte Bereiche nachrechnen.
enum ScanMode: Hashable, CaseIterable {
    case search
    case check
}

/// Abweichender Bereich eines Prüflaufs als Tabellenzeile.
struct CheckRow: Identifiable, Equatable, Sendable {
    let check: BrickSearchCheck
    var id: Edge { check.edges.lowerBound }
}

/// Verwaltet die editierbaren Profileinstellungen und den aktuellen Suchlauf.
@MainActor
@Observable
final class ScanViewModel {
    var profile = RunProfile()
    /// Bewusste Auswahl für die aktuelle GUI-Sitzung, unabhängig vom JSON-Profil.
    var storesResults = false
    /// Suche oder Prüfung einer abgelegten Reihe; Sitzungszustand, nicht im JSON-Profil.
    var mode: ScanMode = .search
    /// Name der zu prüfenden Reihe der geöffneten Ablage.
    var checkSeries: String?
    /// Auch bereits bestandene Bereiche erneut prüfen (wie `--recheck`).
    var recheck = false
    /// Bereiche größter Kanten, auf die die Prüfung begrenzt ist; leer prüft alle abgelegten Bereiche.
    var checkWithin: [RunProfile.EdgeRange] = []
    /// Geprüfte, übereinstimmende und abweichende Bereiche des laufenden oder letzten Prüflaufs.
    private(set) var checkedCount = 0
    private(set) var matchedCount = 0
    private(set) var mismatches: [CheckRow] = []
    var selectedMismatch: CheckRow.ID?
    /// Ob Prüfverfahren und Reihe übereinstimmen (keine unabhängige Prüfung).
    private(set) var isSelfCheck = false
    private var isStoredScan = false

    var errorMessage: String?
    private var allRows: [BrickRow] = []
    private var pendingRows: [BrickRow] = []
    private var receivedFirstBatch = false
    private var lastRowsUpdate: ContinuousClock.Instant?
    @ObservationIgnored private var rowsUpdateTask: Task<Void, Never>?
    @ObservationIgnored private var rowsUpdateRevision = 0
    private(set) var rows: [BrickRow] = []
    /// Alle empfangenen Ziegel einschließlich noch nicht in die Tabelle übernommener Ergebnisse.
    var receivedBrickCount: Int { allRows.count + pendingRows.count }
    var selectedBrick: Brick?

    /// Übernimmt das Gesamtergebnis sortiert in die Tabelle und bereinigt die Auswahl.
    private func updateVisibleRows() {
        rowsUpdateRevision += 1
        rowsUpdateTask?.cancel()
        rowsUpdateTask = nil
        rows = allRows
        sortRows()
        if let selectedBrick, !rows.contains(where: { $0.id == selectedBrick }) {
            self.selectedBrick = nil
        }
    }
    /// Übernimmt gesammelte Teilergebnisse gebündelt in die sortierte Tabelle.
    private func flushPendingRows() {
        guard !pendingRows.isEmpty else { return }
        allRows.append(contentsOf: pendingRows)
        pendingRows.removeAll(keepingCapacity: false)
        updateVisibleRows()
        lastRowsUpdate = ContinuousClock.now
    }

    /// Bereitet einen unveränderlichen Ergebnisstand außerhalb des MainActor auf.
    private func flushPendingRowsInBackground() {
        guard !pendingRows.isEmpty, rowsUpdateTask == nil else { return }
        allRows.append(contentsOf: pendingRows)
        pendingRows.removeAll(keepingCapacity: false)
        lastRowsUpdate = ContinuousClock.now
        rowsUpdateRevision += 1
        let revision = rowsUpdateRevision
        let snapshot = allRows
        let comparators = sortOrder + [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)]
        rowsUpdateTask = Task { [weak self] in
            let worker = Task.detached(priority: .userInitiated) {
                snapshot.sorted(using: comparators)
            }
            let visible = await worker.value
            guard !Task.isCancelled, let self, self.rowsUpdateRevision == revision else { return }
            self.rows = visible
            if let selectedBrick = self.selectedBrick, !visible.contains(where: { $0.id == selectedBrick }) {
                self.selectedBrick = nil
            }
            self.rowsUpdateTask = nil
        }
    }

    var brickCount: Int { rows.count }
    var sortOrder = [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)] {
        didSet { updateVisibleRows() }
    }

    /// Sortiert numerisch; bei Gleichstand entscheiden a, b und c aufsteigend.
    private func sortRows() {
        let tieBreakers = [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)]
        rows.sort(using: sortOrder + tieBreakers)
    }
    private(set) var isScanning = false
    private(set) var resultDescription = ""
    private(set) var progress: Double?
    /// Aufsummierte Brute-Force-Filterstatistik des laufenden oder letzten Suchlaufs.
    private(set) var filterStatistics: BrickSearchFilterStatistics?
    /// Aufsummierte Tripelzahl; nil, solange kein Bereich eine Zählung liefert.
    private(set) var tripletCount: Int?
    private(set) var phaseProgress: BrickSearchProgress.Snapshot?
    /// Suchweg des laufenden oder letzten Suchlaufs; liefert die Phasennamen der Anzeige.
    private(set) var progressPath: BrickSearchPath?
    @ObservationIgnored private var searchProgress: BrickSearchProgress?
    private var completedEdges = 0
    private(set) var elapsed: Duration = .zero
    @ObservationIgnored private var startedAt: ContinuousClock.Instant?
    @ObservationIgnored private var timer: Timer?

    /// Austauschbare Suche für deterministische Tests.
    /// Parameter: Bereich, Ziegel, Filterstatistik und Tripelzahl des Bereichs (je nil, wenn nicht erfasst).
    typealias BatchHandler = @Sendable (ClosedRange<Edge>, [Brick], BrickSearchFilterStatistics?, Int?) async -> Void
    typealias Search = @Sendable (RunProfile, BrickSearchConfiguration, BrickSearchProgress?, @escaping BatchHandler) async throws -> Void

    @ObservationIgnored private let search: Search
    @ObservationIgnored private(set) var scanTask: Task<Void, Never>?
    @ObservationIgnored private var activeRunID: UUID?

    /// Erstellt das Modell mit der asynchronen Core-Bereichsfolge.
    init() {
        self.search = { profile, configuration, progress, deliver in
            let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
            for try await batch in EulerCore.batches(configuration, addOns: addOns) {
                try Task.checkCancellation()
                await deliver(batch.edges, batch.bricks, batch.filterStatistics, batch.tripletCount)
            }
        }
    }

    /// Erstellt das Modell mit einer austauschbaren Bereichssuche für Tests und Vorschauen.
    /// - Parameter batchSearch: Suche mit Rückmeldung abgeschlossener Bereiche.
    init(batchSearch: @escaping @Sendable (RunProfile, @escaping BatchHandler) async throws -> Void) {
        self.search = { profile, _, _, deliver in try await batchSearch(profile, deliver) }
    }

    /// Erstellt aus den Eingabefeldern ein geprüftes Profil.
    /// - Returns: Ein gültiges Profil.
    /// - Throws: Ein Fehler bei ungültigen Zahlen oder Profileinstellungen.
    func makeProfile() throws -> RunProfile {
        try profile.validate()
        return profile
    }

    /// Lädt ein Profil vollständig, bevor die bisherigen Eingaben ersetzt werden.
    /// - Parameter url: Vom Dateidialog freigegebene JSON-Datei.
    func loadProfile(from url: URL) {
        guard !isScanning else { return }
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        do {
            let profile = try RunProfileStore.load(from: url)
            self.profile = profile
            storesResults = false
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Startet die Suche mit einem unveränderlichen Abbild der aktuellen Einstellungen.
    func scan() {
        startScan(storage: nil)
    }

    /// Startet einen fortsetzbaren Scan in der aktuell geöffneten Ablage.
    /// - Parameter store: Geöffnete Ablage und ihre nach Laufende zu aktualisierenden Daten.
    func scan(store: StoreViewModel) {
        guard store.store != nil, !store.isLoading, !store.isSaving else { return }
        startScan(storage: store)
    }

    /// Prüft die gewählte Reihe der geöffneten Ablage mit dem Suchweg des Profils (wie `--check`).
    ///
    /// Die Untergrenze stammt von der Reihe. Ergebnisse legt `StoredCheck` je Bereich ab;
    /// das Modell zählt sie und sammelt abweichende Bereiche.
    /// - Parameter storage: Geöffnete Ablage; wird nach dem Lauf neu gelesen.
    func check(store storage: StoreViewModel) {
        guard !isScanning, let database = storage.store, !storage.isLoading, !storage.isSaving else { return }
        guard let series = storage.series.first(where: { $0.name == checkSeries }) else {
            errorMessage = String(localized: "Bitte eine Reihe zum Prüfen wählen.")
            return
        }
        let profile = self.profile
        let stored: StoredCheck
        do {
            let checker = try BrickSearchConfiguration(
                from: series.lowerEdge, to: max(series.upperEdge ?? series.lowerEdge, series.lowerEdge),
                algorithm: profile.search.algorithm, mode: profile.search.mode, options: profile.search.options,
                workers: profile.run.workers)
            let within = checkWithin.isEmpty ? nil : checkWithin.map { $0.start...$0.end }
            stored = try StoredCheck(store: database, reference: series.name, checker: checker, recheck: recheck, within: within)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        errorMessage = nil
        resetResults()
        isSelfCheck = stored.isSelfCheck
        guard let configuration = stored.configuration else {
            resultDescription = String(localized: "Prüfung \(series.name): nichts zu prüfen")
            return
        }
        storage.isSaving = true
        isStoredScan = true
        isScanning = true
        resultDescription = String(localized: "Prüfung \(series.name): \(stored.ranges.count) Bereiche")
        progress = 0
        progressPath = configuration.path
        let progressState = profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
        searchProgress = progressState
        phaseProgress = progressState?.snapshotIfAvailable()
        startTimer()

        let runID = UUID()
        activeRunID = runID
        let total = stored.ranges.count
        scanTask = Task { [weak self] in
            let worker = Task.detached(priority: .userInitiated) { [weak self] in
                let addOns = profile.coreAddOns(progress: progressState, forceCancellation: true)
                try await stored.run(profileName: profile.name, addOns: addOns) { check in
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.checkedCount += 1
                        if check.isMatch {
                            self.matchedCount += 1
                        } else {
                            self.mismatches.append(CheckRow(check: check))
                        }
                        self.progress = Double(self.checkedCount) / Double(total)
                    }
                }
            }
            do {
                try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                try Task.checkCancellation()
                guard let self, self.activeRunID == runID else { return }
                self.progress = 1
            } catch {
                guard let self, self.activeRunID == runID else { return }
                if error is CancellationError {
                    self.resultDescription = String(localized: "Prüfung abgebrochen – unvollständig")
                } else {
                    self.errorMessage = error.localizedDescription
                    self.resultDescription += String(localized: " – unvollständig")
                }
            }
            guard let self, self.activeRunID == runID else { return }
            self.phaseProgress = self.searchProgress?.snapshot()
            if let phase = self.phaseProgress {
                self.elapsed = phase.elapsed
                self.startedAt = nil
            }
            self.finishTiming()
            do {
                try await storage.reload()
            } catch {
                self.errorMessage = self.errorMessage ?? error.localizedDescription
            }
            storage.isSaving = false
            self.isStoredScan = false
            self.activeRunID = nil
            self.isScanning = false
            self.scanTask = nil
        }
    }

    /// Verwendet dieselbe Ergebnisanzeige für freie und gespeicherte Scans.
    /// - Parameter storage: Bei nil wird der vollständige Auftrag ohne Ablage ausgeführt.
    private func startScan(storage: StoreViewModel?) {
        guard !isScanning else { return }
        let profile = self.profile
        let configuration: BrickSearchConfiguration
        do {
            configuration = try profile.configuration()
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        errorMessage = nil
        let database = storage?.store
        storage?.isSaving = true
        isStoredScan = database != nil
        isScanning = true
        resetResults()
        resultDescription = "\(profile.name): \(profile.run.rangesText)"
        searchProgress = database == nil && profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
        progressPath = configuration.path
        if let snapshot = searchProgress?.snapshotIfAvailable() {
            phaseProgress = snapshot
        }
        startTimer()

        let runID = UUID()
        activeRunID = runID
        let search = self.search
        let initialProgress = searchProgress
        scanTask = Task { [weak self] in
            // Explizit außerhalb des MainActor rechnen und Abbruch weiterreichen.
            let worker = Task.detached(priority: .userInitiated) { [weak self] in
                try Task.checkCancellation()
                let stored = try database.map { try StoredSearch(store: $0, configuration: configuration) }
                if let stored, stored.remaining == nil {
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.resultDescription += String(localized: " – bereits vollständig abgedeckt")
                    }
                    return
                }
                let requested = stored?.remaining ?? configuration
                let totalEdges = requested.selection.reduce(0) { $0 + $1.count }
                let deliver: BatchHandler = { [weak self] range, bricks, statistics, triplets in
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.pendingRows.append(contentsOf: bricks.map { BrickRow(brick: $0) })
                        if let statistics {
                            self.filterStatistics = (self.filterStatistics ?? BrickSearchFilterStatistics()) + statistics
                        }
                        if let triplets {
                            self.tripletCount = (self.tripletCount ?? 0) + triplets
                        }
                        if !self.receivedFirstBatch {
                            self.receivedFirstBatch = true
                            self.lastRowsUpdate = ContinuousClock.now
                            self.flushPendingRowsInBackground()
                        }
                        self.completedEdges += range.upperBound - range.lowerBound + 1
                        self.progress = Double(self.completedEdges) / Double(totalEdges)
                    }
                }
                if let stored {
                    let progress = profile.collectsProgress ? BrickSearchProgress(configuration: requested) : nil
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.searchProgress = progress
                    }
                    try Task.checkCancellation()
                    let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
                    try await stored.run(profileName: profile.name, addOns: addOns) { batch in
                        await deliver(batch.edges, batch.bricks, batch.filterStatistics, batch.tripletCount)
                    }
                } else {
                    try await search(profile, configuration, initialProgress, deliver)
                }
            }
            do {
                try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                try Task.checkCancellation()
                guard let self, self.activeRunID == runID else { return }
                self.progress = 1
                self.phaseProgress = self.searchProgress?.snapshot()
            } catch {
                guard let self, self.activeRunID == runID else { return }
                if error is CancellationError {
                    self.resultDescription = "Abgebrochen – Ergebnis unvollständig"
                } else {
                    self.errorMessage = error.localizedDescription
                    self.resultDescription += " – Ergebnis unvollständig"
                }
            }
            guard let self, self.activeRunID == runID else { return }
            self.phaseProgress = self.searchProgress?.snapshot()
            if let phase = self.phaseProgress {
                self.elapsed = phase.elapsed
            } else if let start = self.startedAt {
                self.elapsed = start.duration(to: .now)
            }
            self.startedAt = nil
            self.timer?.invalidate()
            self.timer = nil
            await self.rowsUpdateTask?.value
            guard self.activeRunID == runID else { return }
            self.flushPendingRowsInBackground()
            await self.rowsUpdateTask?.value
            guard self.activeRunID == runID else { return }
            self.finishTiming()
            if let storage {
                do {
                    try await storage.reload()
                } catch {
                    self.errorMessage = self.errorMessage ?? error.localizedDescription
                }
                storage.isSaving = false
                self.isStoredScan = false
            }
            self.activeRunID = nil
            self.isScanning = false
            self.scanTask = nil
        }
    }

    /// Leert Ergebnisse, Zähler und Fortschritt vor einem neuen Such- oder Prüflauf.
    private func resetResults() {
        rowsUpdateRevision += 1
        rowsUpdateTask?.cancel()
        rowsUpdateTask = nil
        allRows = []
        pendingRows = []
        receivedFirstBatch = false
        lastRowsUpdate = nil
        rows = []
        selectedBrick = nil
        progress = nil
        filterStatistics = nil
        tripletCount = nil
        phaseProgress = nil
        completedEdges = 0
        elapsed = .zero
        checkedCount = 0
        matchedCount = 0
        mismatches = []
        selectedMismatch = nil
        isSelfCheck = false
    }

    /// Startet die Zeitmessung und aktualisiert Fortschritt und Tabelle etwa zehnmal je Sekunde.
    private func startTimer() {
        let clock = ContinuousClock()
        startedAt = clock.now
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let start = self.startedAt else { return }
                if let snapshot = self.searchProgress?.snapshotIfAvailable() {
                    self.phaseProgress = snapshot
                }
                self.elapsed = start.duration(to: clock.now)
                if let lastUpdate = self.lastRowsUpdate,
                   lastUpdate.duration(to: clock.now) >= .milliseconds(300) {
                    self.flushPendingRowsInBackground()
                }
            }
        }
    }

    /// Hält die verstrichene monotone Zeit fest.
    private func finishTiming() {
        if let startedAt { elapsed = startedAt.duration(to: ContinuousClock().now) }
        startedAt = nil
        timer?.invalidate()
        timer = nil
    }

    /// Bricht die Berechnung kooperativ ab und behält bisherige Teilergebnisse.
    func stop() {
        guard activeRunID != nil else { return }
        // Erst nach dem Status-Update in SQLite einen neuen gespeicherten Lauf zulassen.
        if isStoredScan {
            scanTask?.cancel()
            return
        }
        activeRunID = nil
        if pendingRows.isEmpty { updateVisibleRows() } else { flushPendingRows() }
        if let snapshot = searchProgress?.snapshotIfAvailable() {
            phaseProgress = snapshot
            elapsed = snapshot.elapsed
            startedAt = nil
        }
        finishTiming()
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        resultDescription = "Abgebrochen – Ergebnis unvollständig"
    }
}
