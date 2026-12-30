import EulerZiegelCore
import Foundation
import Observation

/// Verwaltet die auf Anfrage geöffnete Ergebnisablage unabhängig vom Scan.
@MainActor
@Observable
final class StoreViewModel {
    private static let recentStoresKey = "recentStorePaths"
    /// Datenbank, die beim nächsten Start wieder geöffnet wird; fehlt nach „Schließen“.
    private static let openStoreKey = "openStorePath"
    /// Höchstzahl gemerkter Datenbanken im Menü „Zuletzt geöffnet“.
    static let recentLimit = 5
    private let defaults: UserDefaults?
    /// Zuletzt geöffnete Datenbanken, neueste zuerst.
    private(set) var recentStoreURLs: [URL] = []

    /// Nur die App übergibt dauerhafte Einstellungen. Vorschauen und Tests bleiben lokal.
    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        if let paths = defaults?.stringArray(forKey: Self.recentStoresKey) {
            recentStoreURLs = paths.map { URL(fileURLWithPath: $0) }
        }
    }

    /// Setzt eine Datei an die Spitze der Liste und kürzt sie auf die Höchstzahl.
    private func remember(_ url: URL) {
        let url = url.standardizedFileURL
        var urls = recentStoreURLs.filter { $0.standardizedFileURL != url }
        urls.insert(url, at: 0)
        setRecent(Array(urls.prefix(Self.recentLimit)))
    }

    private func setRecent(_ urls: [URL]) {
        guard urls != recentStoreURLs else { return }
        recentStoreURLs = urls
        defaults?.set(urls.map(\.path), forKey: Self.recentStoresKey)
    }

    /// Leert das Menü „Zuletzt geöffnet“; die geöffnete Datenbank bleibt offen.
    func clearRecentStores() { setRecent([]) }

    private(set) var store: SQLiteStore?
    var storeURL: URL? { store?.url }
    private(set) var series: [SQLiteStore.Series] = []
    private(set) var check: CheckRequest?
    var checkableSeries: [SQLiteStore.Series] { series.filter { $0.ranges > 0 } }

    /// Ohne Vorgabe bleibt die bisherige Auswahl erhalten. Ein Reihenwechsel beginnt neu.
    @discardableResult
    func selectCheck(_ requested: SQLiteStore.Series? = nil, scan: ScanViewModel) -> Bool {
        guard !scan.isScanning else { return false }
        if let check, requested == nil || requested == check.series {
            // Profil oder Auswahl können sich bei ausgeblendetem Prüfformular geändert haben; prepare plant dann neu.
            if !isSaving && !isLoading { check.viewModel.prepare(series: check.series, storage: self) }
            return true
        }
        guard !isLoading, !isSaving, let selected = requested ?? checkableSeries.first,
              selected.ranges > 0, series.contains(selected) else { return false }
        let model = CheckViewModel(scan: scan)
        model.prepare(series: selected, storage: self)
        check = CheckRequest(series: selected, viewModel: model)
        return true
    }

    /// Neueste Läufe zuerst.
    private(set) var runs: [RunRecord] = []
    private(set) var brickCount = 0
    /// Größe und freier Platz der Datei; nil ohne geöffnete Ablage.
    private(set) var fileSpace: SQLiteStore.FileSpace?
    var checkRunCount: Int { runs.count { $0.checkedSeries != nil } }
    var checkedEdgeCount: Int { series.reduce(0) { $0 + $1.checkedEdges } }
    private(set) var isLoading = false
    /// Laufendes stilles Neuladen; ein reguläres Laden wartet darauf.
    @ObservationIgnored private var refreshing: Task<Void, Never>?
    /// Ob die geöffnete Ablage als nächste Startdatenbank gilt; nicht bei `EULERZIEGEL_STORE`.
    @ObservationIgnored private var remembersStore = false
    /// Zählt Ladevorgänge mit geändertem Bestand; Ansichten mit eigenen Abfragen lesen danach neu.
    private(set) var revision = 0
    /// Verhindert einen Wechsel der Zielablage bis zum Abschluss des Schreibvorgangs.
    var isSaving = false
    var errorMessage: String?

    /// Öffnet beim Start eines Fensters die Datenbank wie die CLI: `EULERZIEGEL_STORE`, sonst
    /// die beim letzten Beenden geöffnete. Ohne beides bleibt das Fenster ohne Datenbank.
    ///
    /// Eine Datenbank aus der Umgebung wird nicht als nächste Startdatenbank gemerkt, damit eine
    /// ohne die Variable gestartete App nicht die Dev-Datenbank öffnet.
    /// - Parameter environment: Umgebung des Prozesses.
    func openAtLaunch(environment: [String: String] = ProcessInfo.processInfo.environment) async {
        guard store == nil, !isLoading, !isSaving else { return }
        if StoreLocation.fromEnvironment(environment) != nil {
            // load stellt Fehler für den gemeinsamen Dialog bereit.
            try? await load(persistent: false) { try SQLiteStore(url: StoreLocation.resolve(path: nil, environment: environment)) }
            return
        }
        guard let path = defaults?.string(forKey: Self.openStoreKey) else { return }
        let url = URL(fileURLWithPath: path)
        guard (try? url.checkResourceIsReachable()) == true else {
            defaults?.removeObject(forKey: Self.openStoreKey)
            return
        }
        try? await load { try SQLiteStore(url: url) }
    }

    /// Ersetzt die bisherige Ablage erst nach vollständigem Einlesen.
    /// - Parameter url: Vom Benutzer gewählte SQLite-Datei.
    /// - Throws: Fehler beim Öffnen, Prüfen oder Lesen der Ablage.
    func open(url: URL) async throws {
        guard !isSaving else { return }
        try await load { try SQLiteStore(url: url) }
    }

    /// Öffnet eine gemerkte Datenbank; eine fehlende Datei wird gemeldet und vergessen.
    /// - Parameter url: Eintrag aus `recentStoreURLs`.
    func openRecent(_ url: URL) async {
        guard !isSaving else { return }
        guard (try? url.checkResourceIsReachable()) == true else {
            setRecent(recentStoreURLs.filter { $0 != url })
            errorMessage = CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]).localizedDescription
            return
        }
        // load stellt den Fehler für den gemeinsamen Dialog bereit.
        try? await load { try SQLiteStore(url: url) }
    }

    /// Reserviert einen neuen Dateinamen exklusiv, bevor SQLite das Schema anlegt.
    /// - Parameter url: Ziel der neuen Ablage.
    /// - Throws: Datei- oder SQLite-Fehler. Die bisherige Ablage bleibt geöffnet.
    func create(url: URL) async throws {
        guard !isSaving else { return }
        try await load {
            try Data().write(to: url, options: .withoutOverwriting)
            return try SQLiteStore(url: url)
        }
    }

    /// Ob gerade eine Sicherung läuft.
    private(set) var isBackingUp = false

    /// Sichert die geöffnete Ablage außerhalb des Hauptthreads, auch während ein Lauf schreibt.
    /// - Parameter url: Zieldatei; eine vorhandene Datei wird ersetzt (der Sichern-Dialog hat gefragt).
    /// - Throws: Sicherungs- oder Dateifehler; der Fehler steht auch für den gemeinsamen Dialog bereit.
    func backup(to url: URL) async throws {
        guard let store, !isBackingUp else { return }
        isBackingUp = true
        defer { isBackingUp = false }
        do {
            try await Task.detached(priority: .userInitiated) {
                try store.backup(to: url, replacing: true)
            }.value
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    /// Gibt die Ablage und alle aus ihr geladenen Daten nach Abschluss laufender Zugriffe frei.
    ///
    /// Vergisst die Startdatenbank nur, wenn sie die eigene ist; eine Datenbank aus der Umgebung
    /// oder die eines anderen Fensters bleibt gemerkt.
    func close() {
        guard !isSaving, !isLoading else { return }
        if remembersStore, let store, defaults?.string(forKey: Self.openStoreKey) == store.url.path {
            defaults?.removeObject(forKey: Self.openStoreKey)
        }
        remembersStore = false
        check = nil
        store = nil
        series = []
        runs = []
        brickCount = 0
        fileSpace = nil
        errorMessage = nil
    }

    /// Aktualisiert den Bestand, sofern eine Ablage geöffnet ist.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func reload() async throws {
        guard let store else { return }
        try await load(persistent: remembersStore) { store }
    }

    /// Liest den Bestand still neu, etwa nachdem die CLI in dieselbe Datenbank geschrieben hat.
    ///
    /// Setzt `isLoading` nicht, damit Knöpfe und Ansichten ruhig bleiben. Übersprungen, solange
    /// geladen oder gespeichert wird; ein eigener Lauf liest danach ohnehin neu. Unveränderter
    /// Bestand löst keine Aktualisierung der Ansichten aus.
    func refresh() async {
        guard let store, !isLoading, !isSaving, refreshing == nil else { return }
        // load stellt den Fehler für den gemeinsamen Dialog bereit.
        let task = Task { _ = try? await load(quiet: true) { store } }
        refreshing = task
        await task.value
        refreshing = nil
    }

    /// Liest nur die Ziegel der ausgewählten Reihe außerhalb des Hauptthreads.
    /// - Parameter series: Vollständiger Reihenname.
    /// - Returns: Tabellenzeilen in Kantenreihenfolge, ohne Ablage eine leere Liste.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func bricks(series: String) async throws -> [BrickRow] {
        guard let store else { return [] }
        return try await Task.detached(priority: .userInitiated) {
            try store.bricks(series: series).map(BrickRow.init)
        }.value
    }

    /// Liest die Lücken einer Reihe außerhalb des Hauptthreads.
    /// - Parameter series: Reihe der geöffneten Ablage.
    /// - Returns: Lücken aufsteigend; ohne Ablage eine leere Liste.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func gaps(series: SQLiteStore.Series) async throws -> [ClosedRange<EulerZiegelCore.Edge>] {
        guard let store else { return [] }
        return try await Task.detached(priority: .userInitiated) {
            try store.gaps(series: series)
        }.value
    }

    /// Liest die Vollständigkeitskarte einer Reihe außerhalb des Hauptthreads.
    /// - Parameter series: Reihe der geöffneten Ablage.
    /// - Returns: Stücke von der Untergrenze bis zur größten gesicherten Kante; leer ohne Ablage.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func coverageMap(series: SQLiteStore.Series) async throws -> [SQLiteStore.CoverageSegment] {
        guard let store else { return [] }
        return try await Task.detached(priority: .userInitiated) {
            try store.coverageMap(series: series)
        }.value
    }

    /// Liest die Zählreihe einer Reihe außerhalb des Hauptthreads.
    /// - Parameter series: Reihe der geöffneten Ablage.
    /// - Returns: Vollständige Grenze und Zählwerte; nil ohne Ablage.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func countSeries(series: SQLiteStore.Series) async throws -> SQLiteStore.CountSeries? {
        guard let store else { return nil }
        return try await Task.detached(priority: .userInitiated) {
            try store.countSeries(series: series)
        }.value
    }

    /// Zählt die Kanten der geplanten Auswahl eines Suchlaufs, die seine Reihe noch nicht abdeckt,
    /// außerhalb des Hauptthreads.
    /// - Parameter run: Suchlauf der geöffneten Ablage.
    /// - Returns: Offene Kanten; nil ohne Ablage.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func openEdges(run: RunRecord) async throws -> Int? {
        guard let store else { return nil }
        return try await Task.detached(priority: .userInitiated) {
            let covered = try store.coverage(for: run.contract).ranges
            return Self.openEdges(in: run.execution?.selection ?? [run.contract.edges], covered: covered)
        }.value
    }

    /// Kanten einer Auswahl außerhalb der abgedeckten Bereiche.
    /// - Parameters:
    ///   - selection: Geplante Bereiche größter Kanten.
    ///   - covered: Abgedeckte Bereiche der Reihe, ohne Überlappung untereinander.
    /// - Returns: Anzahl offener Kanten.
    nonisolated static func openEdges(in selection: [ClosedRange<EulerZiegelCore.Edge>],
                                      covered: [ClosedRange<EulerZiegelCore.Edge>]) -> Int {
        selection.reduce(0) { total, range in
            let overlap = covered.reduce(0) { sum, piece in
                sum + max(0, min(range.upperBound, piece.upperBound) - max(range.lowerBound, piece.lowerBound) + 1)
            }
            return total + range.count - overlap
        }
    }

    /// Liest die Rechenzeiten der Bereiche eines Laufs außerhalb des Hauptthreads.
    /// - Parameter run: Laufkennung.
    /// - Returns: Anzahl, Summe und längste Rechenzeit; nil ohne Ablage oder ohne erfasste Zeiten.
    /// - Throws: Lesefehler der geöffneten Ablage.
    func rangeTimes(run: UUID) async throws -> (count: Int, total: Double, longest: Double)? {
        guard let store else { return nil }
        return try await Task.detached(priority: .userInitiated) {
            try store.rangeTimes(run: run)
        }.value
    }

    /// Führt nur einen Ladevorgang gleichzeitig aus und behält bei Fehlern den letzten Bestand.
    /// - Parameter source: Öffnet eine neue Ablage oder liefert die aktuelle.
    /// - Throws: Der in der Oberfläche angezeigte Ablagefehler.
    /// - Parameters:
    ///   - quiet: Stilles Neuladen ohne `isLoading`; unveränderten Bestand nicht neu zuweisen und
    ///     nichts übernehmen, wenn inzwischen eine andere oder keine Ablage geöffnet ist.
    ///   - source: Öffnet die Ablage oder liefert die geöffnete.
    private func load(quiet: Bool = false, persistent: Bool = true, _ source: @Sendable @escaping () throws -> SQLiteStore) async throws {
        if !quiet {
            await refreshing?.value
            guard !isLoading else { return }
            isLoading = true
        }
        defer { if !quiet { isLoading = false } }
        do {
            // Die SQLite-Konsistenzprüfung kann bei großen Ablagen länger dauern.
            let snapshot = try await Task.detached(priority: .userInitiated) {
                let store = try source()
                return try (store, store.series(), Array(store.runs().reversed()), store.brickCount(), store.fileSpace())
            }.value
            if quiet, store !== snapshot.0 || (series == snapshot.1 && runs == snapshot.2 && brickCount == snapshot.3) {
                // Der freie Platz ändert sich auch ohne neuen Bestand, etwa nach `VACUUM` von außen.
                if store === snapshot.0, fileSpace != snapshot.4 { fileSpace = snapshot.4 }
                return
            }
            if store !== snapshot.0 { check = nil }
            (store, series, runs, brickCount, fileSpace) = snapshot
            revision += 1
            if let current = check {
                if let updated = series.first(where: { $0.id == current.series.id && $0.ranges > 0 }) {
                    check = CheckRequest(series: updated, viewModel: current.viewModel)
                    if !current.viewModel.isRunning {
                        current.viewModel.prepare(series: updated, storage: self, reloadRanges: true)
                        await current.viewModel.preparation?.value
                    }
                } else {
                    check = nil
                }
            }
            // Stilles Neuladen lässt eine offene Fehlermeldung anderer Vorgänge stehen.
            if !quiet {
                remember(snapshot.0.url)
                remembersStore = persistent
                if persistent { defaults?.set(snapshot.0.url.path, forKey: Self.openStoreKey) }
                errorMessage = nil
            }
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}
