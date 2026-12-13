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

    /// Volumen des Suchergebnisses.
    var volume: Decimal { brick.volume }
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

/// Verwaltet die editierbaren Profileinstellungen und den aktuellen Suchlauf.
@MainActor
@Observable
final class ScanViewModel {
    var profile = RunProfile()

    var errorMessage: String?
    private var allRows: [BrickRow] = []
    private var pendingRows: [BrickRow] = []
    private var receivedFirstBatch = false
    private var lastRowsUpdate: ContinuousClock.Instant?
    @ObservationIgnored private var rowsUpdateTask: Task<Void, Never>?
    @ObservationIgnored private var rowsUpdateRevision = 0
    private(set) var rows: [BrickRow] = []
    var totalBrickCount: Int { allRows.count }
    /// Alle empfangenen Ziegel einschließlich noch nicht in die Tabelle übernommener Ergebnisse.
    var receivedBrickCount: Int { allRows.count + pendingRows.count }
    var selectedBrick: Brick?
    var onlyPrimitive = false {
        didSet { updateVisibleRows() }
    }

    /// Filtert nur die Ansicht; Gesamtergebnis und Suchprofil bleiben erhalten.
    private func updateVisibleRows() {
        rowsUpdateRevision += 1
        rowsUpdateTask?.cancel()
        rowsUpdateTask = nil
        rows = onlyPrimitive ? allRows.filter { $0.brick.isPrimitive } : allRows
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
        let primitiveOnly = onlyPrimitive
        let comparators = sortOrder + [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)]
        rowsUpdateTask = Task { [weak self] in
            let worker = Task.detached(priority: .userInitiated) {
                var visible = primitiveOnly ? snapshot.filter { $0.brick.isPrimitive } : snapshot
                visible.sort(using: comparators)
                return visible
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
    private(set) var progressAlgorithm = BrickSearchConfiguration.defaultAlgorithm
    private(set) var progressMode = BrickSearchConfiguration.defaultMode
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

    /// Erstellt das Modell mit einer austauschbaren Suche für Tests.
    /// - Parameter search: Suche mit unveränderlichem Profil.
    init(search: @escaping @Sendable (RunProfile) async throws -> [Brick]) {
        self.search = { profile, _, _, deliver in
            let bricks = try await search(profile)
            await deliver(profile.run.start...profile.run.end, bricks, nil, nil)
        }
    }

    /// Erstellt das Modell mit einer austauschbaren Bereichssuche für Tests.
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
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Startet die Suche mit einem unveränderlichen Abbild der aktuellen Einstellungen.
    func scan() {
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
        isScanning = true
        rowsUpdateRevision += 1
        rowsUpdateTask?.cancel()
        rowsUpdateTask = nil
        allRows = []
        pendingRows = []
        receivedFirstBatch = false
        lastRowsUpdate = nil
        rows = []
        selectedBrick = nil
        resultDescription = "\(profile.name): \(profile.run.start.formatted(.number))…\(profile.run.end.formatted(.number))"
        progress = nil
        filterStatistics = nil
        tripletCount = nil
        searchProgress = profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
        progressAlgorithm = profile.search.algorithm
        progressMode = profile.search.mode
        phaseProgress = nil
        if let snapshot = searchProgress?.snapshotIfAvailable() {
            phaseProgress = snapshot
        }
        completedEdges = 0
        elapsed = .zero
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

        let runID = UUID()
        activeRunID = runID
        let search = self.search
        let searchProgress = self.searchProgress
        scanTask = Task { [weak self] in
            // Explizit außerhalb des MainActor rechnen und Abbruch weiterreichen.
            let worker = Task.detached(priority: .userInitiated) {
                try Task.checkCancellation()
                try await search(profile, configuration, searchProgress) { [weak self] range, bricks, statistics, triplets in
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
                        self.progress = Double(self.completedEdges) / Double(profile.run.end - profile.run.start + 1)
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
            self.activeRunID = nil
            self.isScanning = false
            self.scanTask = nil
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
