import Foundation
import EulerZiegelCore
import Observation
import Synchronization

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

/// Eingang der Lieferungen eines Scans: nimmt Batches ohne Wechsel auf den MainActor an.
///
/// Der Core zählt ein Teilstück erst nach der Lieferung als erledigt (`RunControl.outstandingChunks`).
/// Lieferte jeder Batch direkt auf den MainActor, stauten sich bei vielen kurzen Teilstücken
/// (etwa Gauß ab 10⁸) die Batches, während der Haupt-Thread zeichnet; Pause und Laufende
/// warteten dann auf diesen Rückstau. Der Eingang nimmt sofort an, die Ansicht übernimmt
/// den Inhalt gebündelt (`ScanViewModel.drainInbox`). Je Lauf ein eigener Eingang, damit
/// späte Lieferungen eines gestoppten Laufs verfallen.
final class ScanInbox: Sendable {
    /// Gesammelte, noch nicht übernommene Lieferungen.
    struct Contents {
        var bricks: [Brick] = []
        var statistics: EulerCore.FilterStatistics?
        var triplets: Int?
        var edges = 0
        var batches = 0
        var held: [EulerCore.Batch] = []
        /// Kantenkombinationen der Bereiche mit Filterstatistik (`FilterStatisticsText.combinations`).
        var combinations = 0.0
    }

    private let contents = Mutex(Contents())
    /// Globale Untergrenze aller Kanten des Laufs, Bezug der Kombinationszahl.
    private let minimumEdge: Edge

    init(minimumEdge: Edge = 1) {
        self.minimumEdge = minimumEdge
    }

    /// Nimmt einen berechneten Bereich an.
    func deliver(_ range: ClosedRange<Edge>, _ bricks: [Brick], _ statistics: EulerCore.FilterStatistics?, _ triplets: Int?) {
        contents.withLock { contents in
            contents.bricks += bricks
            if let statistics {
                contents.statistics = (contents.statistics ?? .init()) + statistics
                contents.combinations += FilterStatisticsText.combinations(in: range, minimum: minimumEdge)
            }
            if let triplets { contents.triplets = (contents.triplets ?? 0) + triplets }
            contents.edges += range.count
            contents.batches += 1
        }
    }

    /// Nimmt einen Batch zum Halten an (Scan ohne Ablage).
    func hold(_ batch: EulerCore.Batch) {
        contents.withLock { $0.held.append(batch) }
    }

    /// Gibt alles Gesammelte ab und leert den Eingang.
    func take() -> Contents {
        contents.withLock { contents in
            defer { contents = Contents() }
            return contents
        }
    }
}

/// Verwaltet die editierbaren Profileinstellungen und den aktuellen Suchlauf.
@MainActor
@Observable
final class ScanViewModel {
    var profile = RunProfile()
    var automaticTuning = false {
        didSet { updateParallelism() }
    }

    /// Aktion, die das Profil zuletzt gefüllt hat, mit dem Profil unmittelbar danach.
    struct ProfileOrigin: Equatable {
        let title: String
        let profile: RunProfile
    }

    /// Herkunft des Profils; nil für ein neues Profil.
    private(set) var origin: ProfileOrigin?

    /// Herkunftszeile im Profil, z. B. „Fortsetzen: Reihe 3“.
    var originTitle: String { origin?.title ?? String(localized: "Neues Profil") }

    /// Ob das Profil seit seiner Herkunft geändert wurde. Werte der automatischen Abstimmung zählen nicht.
    var isEditedSinceOrigin: Bool {
        guard let origin else { return false }
        func comparable(_ profile: RunProfile) -> RunProfile {
            var profile = profile
            if automaticTuning {
                profile.run.workers = 0
                profile.run.rangeSize = 0
            }
            return profile
        }
        return comparable(origin.profile) != comparable(profile)
    }

    func updateParallelism() {
        guard automaticTuning, !isScanning else { return }
        let processors = PackageTuning.processors(for: profile.run.priority)
        var proposal = profile
        proposal.suggestParallelism(processors: processors)
        if profile.run != proposal.run { profile.run = proposal.run }
    }

    /// Bewusste Auswahl für die aktuelle GUI-Sitzung, unabhängig vom JSON-Profil.
    var storesResults = false
    private var isStoredScan = false

    /// Berechnete Aussagen des letzten Scans ohne Ablage, bis sie gesichert oder verworfen werden.
    private(set) var held: HeldSearch?
    /// Ob der gehaltene Scan alle gewählten Bereiche berechnet hat.
    private var heldComplete = false
    /// Aktive Rechenzeit früherer Teile eines erweiterten Laufs.
    private var heldPriorSeconds = 0.0
    /// Ein Scan ohne Ablage hat Ergebnisse, die noch nicht gesichert sind.
    var hasUnsavedResults: Bool { held?.isEmpty == false }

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
    /// Angezeigter Stand von „Dimensionen“; übernimmt die Sammlung im Takt `DisplayCadence.activity`.
    private(set) var dimensions = DimensionSummary()
    /// Je übernommenem Paket einmal fortgeschrieben, ohne die Ansicht zu erneuern. Sonst zeichnete
    /// jedes Paket Ansicht und Diagramm neu, und die Lieferungen stauten sich auf dem MainActor.
    @ObservationIgnored private var collectedDimensions = DimensionSummary()
    /// Filterstatistik und Kombinationszahl wie `collectedDimensions`: je Übernahme fortgeschrieben,
    /// im Takt der Laufanzeige veröffentlicht.
    @ObservationIgnored private var collectedStatistics: EulerCore.FilterStatistics?
    @ObservationIgnored private var collectedCombinations: Double?
    /// Sicherungsstand wie `collectedStatistics`: je Übernahme und Sicherung fortgeschrieben, im Takt
    /// der Laufanzeige als `saveStatus` veröffentlicht. Sonst pendelte „offene Kanten“ alle 0,1 s
    /// zwischen 0 und N; nach dem Lauf erscheint jede Sicherung sofort.
    @ObservationIgnored private var collectedSaveStatus: SaveStatus?
    /// Eingang des laufenden Scans; `drainInbox` übernimmt ihn in die Anzeige.
    @ObservationIgnored private var inbox = ScanInbox()
    /// Anzahl aller Bereiche dieses Laufs für den Fortschritt.
    @ObservationIgnored private var totalEdges = 0

    /// Übernimmt die gesammelten Lieferungen gebündelt, wie zuvor jede Lieferung einzeln.
    private func drainInbox() {
        let contents = inbox.take()
        guard contents.batches > 0 || !contents.held.isEmpty else { return }
        for batch in contents.held { held?.add(batch) }
        guard contents.batches > 0 else { return }
        pendingRows.append(contentsOf: contents.bricks.map { BrickRow(brick: $0) })
        collectedDimensions.add(contents.bricks)
        if let statistics = contents.statistics {
            collectedStatistics = (collectedStatistics ?? EulerCore.FilterStatistics()) + statistics
            collectedCombinations = (collectedCombinations ?? 0) + contents.combinations
        }
        if let triplets = contents.triplets {
            tripletCount = (tripletCount ?? 0) + triplets
        }
        if !receivedFirstBatch {
            receivedFirstBatch = true
            lastRowsUpdate = ContinuousClock.now
            flushPendingRowsInBackground()
        }
        completedEdges += contents.edges
        collectedSaveStatus?.computed(contents.edges)
        if totalEdges > 0 { progress = Double(completedEdges) / Double(totalEdges) }
    }

    /// Übernimmt Sammlung, Filterstatistik und Sicherungsstand in die Anzeige, aber nur bei einer Änderung.
    private func publishCollected() {
        if collectedSaveStatus != saveStatus { saveStatus = collectedSaveStatus }
        if collectedDimensions != dimensions { dimensions = collectedDimensions }
        if collectedStatistics != filterStatistics { filterStatistics = collectedStatistics }
        if collectedCombinations != searchedCombinations { searchedCombinations = collectedCombinations }
    }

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
    private(set) var isScanning = false {
        didSet {
            activity.hold(isScanning)
            if !isScanning, collectedSaveStatus != saveStatus { saveStatus = collectedSaveStatus }
        }
    }
    @ObservationIgnored private let activity = RunActivity()
    /// Sicherungsstand des laufenden oder letzten Scans mit Ablage; nil ohne Ablage.
    private(set) var saveStatus: SaveStatus?
    private(set) var control: EulerCore.RunControl?
    /// Statusmeldung des letzten Scans (Abbruch, Erweiterung, bereits gesichert); leer ohne Meldung.
    private(set) var resultDescription = ""
    private(set) var progress: Double?
    /// Aufsummierte Filterstatistik des laufenden oder letzten Suchlaufs.
    private(set) var filterStatistics: EulerCore.FilterStatistics?
    /// Kantenkombinationen der Bereiche, aus denen `filterStatistics` stammt; Bezug für deren Anteile.
    private(set) var searchedCombinations: Double?
    /// Aufsummierte Tripelzahl; nil, solange kein Bereich eine Zählung liefert.
    private(set) var tripletCount: Int?
    var activePackageCount: Int {
        isScanning ? (phaseProgress?.activeFractions.count ?? 0) : 0
    }
    private(set) var phaseProgress: EulerCore.Progress.Snapshot?
    /// Einstellungen, mit denen der laufende oder letzte Suchlauf gestartet wurde.
    private(set) var runSettings: RunSettings?
    @ObservationIgnored private var searchProgress: EulerCore.Progress?
    private var completedEdges = 0
    private(set) var elapsed: Duration = .zero
    @ObservationIgnored private var startedAt: ContinuousClock.Instant?
    @ObservationIgnored private var timer: Timer?

    /// Austauschbare Suche für deterministische Tests.
    /// Parameter: Bereich, Ziegel, Filterstatistik und Tripelzahl des Bereichs (je nil, wenn nicht erfasst).
    typealias BatchHandler = @Sendable (ClosedRange<Edge>, [Brick], EulerCore.FilterStatistics?, Int?) async -> Void
    /// Nimmt jeden berechneten Batch eines Scans ohne Ablage zum Halten entgegen.
    typealias HoldHandler = @Sendable (EulerCore.Batch) async -> Void
    typealias Search = @Sendable (RunProfile, EulerCore.Configuration, EulerCore.Progress?, EulerCore.RunControl,
                                  @escaping BatchHandler, @escaping HoldHandler) async throws -> Void

    @ObservationIgnored private let search: Search
    @ObservationIgnored private(set) var scanTask: Task<Void, Never>?
    @ObservationIgnored private var activeRunID: UUID?

    /// Erstellt das Modell mit der asynchronen Core-Bereichsfolge.
    init() {
        self.search = { profile, configuration, progress, control, deliver, hold in
            let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
            try await EulerCore.forEachBatch(configuration, addOns: addOns, control: control) { batch in
                await deliver(batch.edges, batch.bricks, batch.filterStatistics, batch.tripletCount)
                await hold(batch)
            }
        }
    }

    /// Erstellt das Modell mit einer austauschbaren Bereichssuche für Tests und Vorschauen.
    /// Ein Scan ohne Ablage hält dabei nichts, weil Testsuchen keine Core-Batches liefern.
    /// - Parameter batchSearch: Suche mit Rückmeldung abgeschlossener Bereiche.
    init(batchSearch: @escaping @Sendable (RunProfile, @escaping BatchHandler) async throws -> Void) {
        self.search = { profile, _, _, _, deliver, _ in try await batchSearch(profile, deliver) }
    }

    /// Sichert die gehaltenen Ergebnisse in der geöffneten Ablage; der Lauf-Eintrag entsteht erst jetzt.
    ///
    /// Übernommen werden nur die noch fehlenden Bereiche. Nach einem Fehler bleiben die
    /// Ergebnisse gehalten.
    /// - Parameter storage: Geöffnete Ablage und ihre danach zu aktualisierenden Daten.
    func save(to storage: StoreViewModel) async {
        guard let held, hasUnsavedResults, !isScanning, let store = storage.store,
              !storage.isLoading, !storage.isSaving else { return }
        storage.isSaving = true
        defer { storage.isSaving = false }
        let seconds = heldPriorSeconds + elapsed.inSeconds
        let complete = heldComplete
        do {
            let run = try await Task.detached(priority: .userInitiated) {
                try held.save(to: store, seconds: seconds, complete: complete)
            }.value
            if self.held?.startedAt == held.startedAt { self.held = nil }
            if run == nil { resultDescription = String(localized: "Bereits vollständig gesichert") }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        do {
            try await storage.reload()
        } catch {
            errorMessage = errorMessage ?? error.localizedDescription
        }
    }

    /// Verwirft die gehaltenen Ergebnisse; die Ablage bleibt unverändert.
    func discardUnsavedResults() {
        held = nil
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
            updateParallelism()
            origin = ProfileOrigin(title: String(localized: "Geladen: \(url.lastPathComponent)"), profile: self.profile)
            storesResults = false
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Übernimmt das Grundprofil einer Reihe und als Auswahl ihre Kanten bis zur größten
    /// gesicherten Kante; ein Scan in die Datenbank rechnet dann nur die Lücken.
    /// - Parameters:
    ///   - series: Reihe der geöffneten Datenbank.
    ///   - profileName: Profilname des jüngsten Suchlaufs der Reihe; nil behält den bisherigen.
    /// - Returns: Ob die Übernahme gelang; sonst nennt `errorMessage` den Grund.
    @discardableResult
    func continueSeries(_ series: SQLiteStore.Series, profileName: String? = nil) -> Bool {
        guard let upperEdge = series.upperEdge else {
            errorMessage = String(localized: "Reihe \(series.name) hat noch keine Bereiche.")
            return false
        }
        return adopt(String(localized: "Fortsetzen: Reihe \(series.id)"),
                     path: series.path, options: series.options, minEdge: series.lowerEdge, series: series.name,
                     ranges: [.init(start: series.lowerEdge, end: upperEdge)]) { profile in
            if let profileName { profile.name = profileName }
        }
    }

    /// Übernimmt einen Suchlauf mit Profilname, Grundprofil, geplanter Auswahl und
    /// Ausführungsparametern; ein Scan in die Datenbank rechnet nur, was davon noch fehlt.
    /// Die Add-ons bleiben wie im Editor eingestellt.
    /// - Parameter run: Suchlauf der geöffneten Datenbank.
    /// - Returns: Ob die Übernahme gelang; sonst nennt `errorMessage` den Grund.
    @discardableResult
    func continueRun(_ run: SearchRun) -> Bool {
        let contract = run.contract
        let selection = run.execution?.selection ?? [contract.edges]
        let started = run.startedAt.formatted(date: .numeric, time: .shortened)
        return adopt(String(localized: "Fortsetzen: Lauf vom \(started)"),
                     path: contract.path, options: contract.options, minEdge: contract.lowerEdge,
                     series: contract.series, ranges: selection.map { .init(start: $0.lowerBound, end: $0.upperBound) }) { profile in
            profile.name = run.profileName
            if let execution = run.execution {
                profile.run.workers = execution.workers
                profile.run.rangeSize = execution.rangeSize
                if let priority = execution.priority { profile.run.priority = priority }
            }
        }
    }

    /// Übernimmt die Lücken einer Reihe als Auswahl in das Profil; Grundprofil wie bei „Fortsetzen…“.
    /// - Parameters:
    ///   - series: Reihe der geöffneten Datenbank.
    ///   - gaps: Lücken bis zur größten Kante, aufsteigend.
    ///   - profileName: Profilname des letzten Suchlaufs der Reihe; nil behält den Namen im Editor.
    /// - Returns: Ob die Übernahme gelang; sonst nennt `errorMessage` den Grund.
    @discardableResult
    func continueGaps(_ series: SQLiteStore.Series, gaps: [ClosedRange<Edge>], profileName: String? = nil) -> Bool {
        guard !gaps.isEmpty else {
            errorMessage = String(localized: "Reihe \(series.name) hat keine Lücken.")
            return false
        }
        return adopt(String(localized: "Lücken: Reihe \(series.id)"),
                     path: series.path, options: series.options, minEdge: series.lowerEdge, series: series.name,
                     ranges: gaps.map { .init(start: $0.lowerBound, end: $0.upperBound) }) { profile in
            if let profileName { profile.name = profileName }
        }
    }

    /// Übernimmt einen Suchlauf unverändert, etwa für einen Laufzeitvergleich.
    ///
    /// Anders als „Fortsetzen…“ kommen auch die Add-ons aus den Laufdaten; die automatische
    /// Abstimmung wird ausgeschaltet und nicht in die Datenbank gespeichert, damit der Scan die
    /// ganze Auswahl erneut rechnet.
    /// - Parameter run: Suchlauf der geöffneten Datenbank.
    /// - Returns: Ob die Übernahme gelang; sonst nennt `errorMessage` den Grund.
    @discardableResult
    func repeatRun(_ run: SearchRun) -> Bool {
        guard !isScanning else { return false }
        do {
            let profile = try Self.profile(repeating: run)
            automaticTuning = false
            self.profile = profile
            storesResults = false
            errorMessage = nil
            let started = run.startedAt.formatted(date: .numeric, time: .shortened)
            origin = ProfileOrigin(title: String(localized: "Wiederholen: Lauf vom \(started)"), profile: profile)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Profil mit den Einstellungen eines Suchlaufs: Profilname, Grundprofil, geplante Auswahl,
    /// Worker, Paketgröße, Priorität und Add-ons. Notiz und Zeitbudget bleiben leer, weil die
    /// Laufdaten sie nicht enthalten.
    /// - Parameter run: Suchlauf aus der Datenbank.
    /// - Returns: Geprüftes Profil, etwa für „Lauf wiederholen“ oder „Als Profil sichern…“.
    /// - Throws: ProfileError, wenn der heutige Core die Reihe nicht mehr ergibt.
    static func profile(repeating run: SearchRun) throws -> RunProfile {
        let contract = run.contract
        var profile = RunProfile()
        profile.name = run.profileName
        if let execution = run.execution {
            profile.run.workers = execution.workers
            profile.run.rangeSize = execution.rangeSize
            if let priority = execution.priority { profile.run.priority = priority }
            profile.addOns = addOns(from: execution.addOns)
        }
        let selection = run.execution?.selection ?? [contract.edges]
        try profile.continueSeries(path: contract.path, options: contract.options, minEdge: contract.lowerEdge,
                                   series: contract.series,
                                   ranges: selection.map { .init(start: $0.lowerBound, end: $0.upperBound) })
        return profile
    }

    /// Liest die Add-on-Textform der Laufdaten (`SearchRun.Execution.text`), z. B.
    /// `cancellation,progress,sidePairCapacity=64`; `-` bedeutet alle aus.
    static func addOns(from text: String) -> RunProfile.AddOns {
        var addOns = RunProfile.AddOns()
        guard text != "-" else {
            addOns.enabled = false
            return addOns
        }
        var values: [String: String] = [:]
        for item in text.split(separator: ",") {
            let parts = item.split(separator: "=", maxSplits: 1).map(String.init)
            values[parts[0]] = parts.count > 1 ? parts[1] : ""
        }
        func has(_ addOn: EulerCore.AddOn) -> Bool { values[addOn.rawValue] != nil }
        addOns.general.cancellation = has(.cancellation)
        addOns.general.progress = has(.progress)
        addOns.general.signposts = has(.signposts)
        addOns.path.tripletCount = has(.tripletCount)
        addOns.path.filterStatistics = has(.filterStatistics)
        addOns.path.sidePairCapacity = values[EulerCore.AddOn.sidePairCapacity.rawValue].flatMap { Int($0) } ?? 0
        return addOns
    }

    /// Setzt das Grundprofil einer Reihe in den Editor und schaltet das Sichern in die Datenbank ein.
    private func adopt(_ title: String, path: String, options: EulerCore.Options, minEdge: Edge, series: String,
                       ranges: [RunProfile.EdgeRange], adjust: (inout RunProfile) -> Void = { _ in }) -> Bool {
        guard !isScanning else { return false }
        var profile = self.profile
        adjust(&profile)
        do {
            try profile.continueSeries(path: path, options: options, minEdge: minEdge, series: series, ranges: ranges)
            self.profile = profile
            storesResults = true
            errorMessage = nil
            origin = ProfileOrigin(title: title, profile: profile)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Startet die Suche mit einem unveränderlichen Abbild der aktuellen Einstellungen.
    func scan() {
        startScan(storage: nil)
    }

    /// Ob der ungesicherte Scan um die aktuelle Auswahl erweitert werden kann.
    var canExtend: Bool { hasUnsavedResults && !isScanning }

    /// Erweitert den ungesicherten Scan um die noch nicht berechneten Bereiche der aktuellen Auswahl.
    ///
    /// Suchweg, Optionen und `minEdge` müssen gleich bleiben; sonst ist ein neuer Scan nötig.
    func extend() {
        guard canExtend else { return }
        startScan(storage: nil, extending: true)
    }

    /// Startet einen fortsetzbaren Scan in der aktuell geöffneten Ablage.
    /// - Parameter store: Geöffnete Ablage und ihre nach Laufende zu aktualisierenden Daten.
    func scan(store: StoreViewModel) {
        guard store.store != nil, !store.isLoading, !store.isSaving else { return }
        startScan(storage: store)
    }

    /// Verwendet dieselbe Ergebnisanzeige für freie und gespeicherte Scans.
    /// - Parameters:
    ///   - storage: Bei nil wird der vollständige Auftrag ohne Ablage ausgeführt.
    ///   - extending: Rechnet nur die noch nicht gehaltenen Bereiche und behält die bisherigen Ergebnisse.
    private func startScan(storage: StoreViewModel?, extending: Bool = false) {
        guard !isScanning else { return }
        updateParallelism()
        let profile = self.profile
        var planned: EulerCore.Configuration
        do {
            planned = try profile.configuration()
            if extending, let held {
                guard planned.contract.series == held.configuration.contract.series else {
                    errorMessage = String(localized: "Suchweg, Optionen oder minEdge weichen ab – für diese Auswahl ist ein neuer Scan nötig.")
                    return
                }
                guard let remaining = try planned.remaining(after: held.coverage) else {
                    errorMessage = nil
                    resultDescription = String(localized: "Auswahl bereits berechnet")
                    return
                }
                planned = remaining
            }
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        let configuration = planned
        errorMessage = nil
        let database = storage?.store
        if extending {
            heldPriorSeconds += elapsed.inSeconds
            held?.extend(to: configuration)
        } else {
            heldPriorSeconds = 0
            held = database == nil
                ? HeldSearch(profileName: profile.name, configuration: configuration,
                             addOns: profile.coreAddOns(progress: nil, forceCancellation: true))
                : nil
        }
        heldComplete = false
        storage?.isSaving = true
        isStoredScan = database != nil
        collectedSaveStatus = database == nil ? nil : SaveStatus()
        saveStatus = collectedSaveStatus
        isScanning = true
        rowsUpdateRevision += 1
        rowsUpdateTask?.cancel()
        rowsUpdateTask = nil
        if extending {
            // Bisherige Ergebnisse bleiben sichtbar; neue kommen hinzu.
            allRows.append(contentsOf: pendingRows)
            pendingRows = []
            let added = configuration.selection.map { "\($0.lowerBound.formatted())–\($0.upperBound.formatted())" }
                .joined(separator: ", ")
            resultDescription = String(localized: "Erweitert um \(added)")
        } else {
            allRows = []
            pendingRows = []
            rows = []
            selectedBrick = nil
            dimensions = DimensionSummary()
            collectedDimensions = DimensionSummary()
            collectedStatistics = nil
            collectedCombinations = nil
            filterStatistics = nil
            searchedCombinations = nil
            tripletCount = nil
            resultDescription = ""
        }
        receivedFirstBatch = false
        lastRowsUpdate = nil
        progress = nil
        searchProgress = database == nil && profile.collectsProgress ? EulerCore.Progress(configuration: configuration) : nil
        runSettings = RunSettings(configuration: configuration, addOns: profile.addOns)
        phaseProgress = nil
        if let snapshot = searchProgress?.snapshotIfAvailable() {
            phaseProgress = snapshot
        }
        completedEdges = 0
        elapsed = .zero
        let runID = UUID()
        activeRunID = runID
        let inbox = ScanInbox(minimumEdge: configuration.edges.lowerBound)
        self.inbox = inbox
        totalEdges = 0
        let control = EulerCore.RunControl { [weak self] in
            await self?.publishBeforePause(runID: runID)
        }
        self.control = control
        let clock = ContinuousClock()
        startedAt = clock.now
        timer?.invalidate()
        var lastSnapshot = clock.now - .seconds(1)
        var lastCollected = clock.now
        timer = Timer.scheduledTimer(withTimeInterval: DisplayCadence.intake.inSeconds, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let start = self.startedAt else { return }
                // Laufzeit und Übernahme folgen dem Timer, Aktivitätsanzeige, „Dimensionen“ und
                // Filterstatistik dem ruhigeren Takt der Laufanzeige (`DisplayCadence`).
                if lastSnapshot.duration(to: clock.now) >= DisplayCadence.activity,
                   let snapshot = self.searchProgress?.snapshotIfAvailable() {
                    self.phaseProgress = snapshot
                    lastSnapshot = clock.now
                }
                if lastCollected.duration(to: clock.now) >= DisplayCadence.activity {
                    self.publishCollected()
                    lastCollected = clock.now
                }
                self.elapsed = control.elapsed(since: start)
                self.drainInbox()
                if let lastUpdate = self.lastRowsUpdate,
                   lastUpdate.duration(to: clock.now) >= DisplayCadence.table {
                    self.flushPendingRowsInBackground()
                }
            }
        }

        let search = self.search
        let initialProgress = searchProgress
        scanTask = Task { [weak self] in
            // Explizit außerhalb des MainActor rechnen und Abbruch weiterreichen.
            let worker = Task.detached(priority: configuration.priority.taskPriority) { [weak self] in
                try Task.checkCancellation()
                let stored = try database.map { database in
                    // Lücken schneiden die im Editor geplanten Pakete nur an.
                    try StoredSearch(store: database, configuration: configuration)
                }
                if let stored, stored.remaining == nil {
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.resultDescription = String(localized: "Bereits vollständig abgedeckt")
                    }
                    return
                }
                let requested = stored?.remaining ?? configuration
                let totalEdges = requested.selection.reduce(0) { $0 + $1.count }
                await MainActor.run {
                    guard let self, self.activeRunID == runID else { return }
                    self.totalEdges = totalEdges
                }
                // Ohne Wechsel auf den MainActor: Der Core zählt das Teilstück sofort als geliefert.
                let deliver: BatchHandler = { range, bricks, statistics, triplets in
                    inbox.deliver(range, bricks, statistics, triplets)
                }
                if let stored {
                    let progress = profile.collectsProgress ? EulerCore.Progress(configuration: requested) : nil
                    await MainActor.run {
                        guard let self, self.activeRunID == runID else { return }
                        self.searchProgress = progress
                    }
                    try Task.checkCancellation()
                    let addOns = profile.coreAddOns(progress: progress, forceCancellation: true)
                    let saved: @Sendable ([ClosedRange<Edge>]) -> Void = { [weak self] ranges in
                        Task { @MainActor [weak self] in
                            guard let self, self.activeRunID == runID else { return }
                            self.collectedSaveStatus?.saved(ranges)
                            if !self.isScanning { self.saveStatus = self.collectedSaveStatus }
                        }
                    }
                    try await stored.run(profileName: profile.name, addOns: addOns, control: control,
                                         saved: saved) { batch in
                        await deliver(batch.edges, batch.bricks, batch.filterStatistics, batch.tripletCount)
                    }
                } else {
                    let hold: HoldHandler = { batch in inbox.hold(batch) }
                    try await search(profile, configuration, initialProgress, control, deliver, hold)
                }
            }
            // Das Zeitbudget endet wie Stop; bestätigte Pausen zählen nicht.
            let budget = Task { () -> Bool in
                guard let limit = profile.run.timeLimit,
                      await TimeBudget.wait(seconds: limit, control: control) else { return false }
                worker.cancel()
                return true
            }
            defer { budget.cancel() }
            do {
                try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                // Ein gespeicherter Lauf hat seinen Endstatus bereits verbindlich geschrieben.
                if database == nil { try Task.checkCancellation() }
                guard let self, self.activeRunID == runID else { return }
                self.progress = 1
                self.heldComplete = database == nil
            } catch {
                guard let self, self.activeRunID == runID else { return }
                budget.cancel()
                if error is CancellationError, await budget.value {
                    self.resultDescription = String(localized: "Zeitbudget erreicht – Ergebnis unvollständig")
                } else if error is CancellationError {
                    self.resultDescription = String(localized: "Abgebrochen – Ergebnis unvollständig")
                } else {
                    self.errorMessage = error.localizedDescription
                    self.resultDescription = String(localized: "Ergebnis unvollständig")
                }
            }
            guard let self, self.activeRunID == runID else { return }
            self.drainInbox()
            self.finishTiming(snapshot: self.searchProgress?.snapshot())
            await self.rowsUpdateTask?.value
            guard self.activeRunID == runID else { return }
            self.flushPendingRowsInBackground()
            await self.rowsUpdateTask?.value
            guard self.activeRunID == runID else { return }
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

    /// Wartet auch auf eine Sortierung, die beim Eingang des letzten Pakets noch lief.
    private func publishBeforePause(runID: UUID) async {
        guard activeRunID == runID else { return }
        drainInbox()
        publishCollected()
        await rowsUpdateTask?.value
        guard activeRunID == runID else { return }
        flushPendingRowsInBackground()
        await rowsUpdateTask?.value
    }

    /// Hält die aktive Zeit ohne bestätigte Pausen fest.
    private func finishTiming(snapshot: EulerCore.Progress.Snapshot?) {
        publishCollected()
        if let snapshot {
            phaseProgress = snapshot
            elapsed = snapshot.elapsed
        } else if let startedAt {
            elapsed = control?.elapsed(since: startedAt) ?? startedAt.duration(to: .now)
        }
        control = nil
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
        drainInbox()
        activeRunID = nil
        if pendingRows.isEmpty { updateVisibleRows() } else { flushPendingRows() }
        finishTiming(snapshot: searchProgress?.snapshotIfAvailable())
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        resultDescription = String(localized: "Abgebrochen – Ergebnis unvollständig")
    }
}
