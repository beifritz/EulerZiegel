import Foundation
import EulerZiegelCore
import Observation

/// Tabellenzeile mit stabiler Identität aus den drei unveränderlichen Kanten.
struct BrickRow: Identifiable {
    let brick: Brick
    var id: Brick { brick }
    var a: Int { brick.a }
    var b: Int { brick.b }
    var c: Int { brick.c }
}

/// Verwaltet die editierbaren Profileinstellungen und den aktuellen Suchlauf.
@MainActor
@Observable
final class ScanViewModel {
    var profileName = "Standard"
    var startText = "1"
    var endText = "1000"
    var algorithm = BrickSearchConfiguration.defaultAlgorithm {
        didSet { reconcileOptions() }
    }
    var mode = BrickSearchConfiguration.defaultMode {
        didSet { reconcileOptions() }
    }
    var filters: RunProfile.Filters = .none
    var parity = BrickSearchConfiguration.defaultParity
    private var workers = BrickSearchConfiguration.defaultWorkers
    private var rangeSize = BrickSearchConfiguration.defaultRangeSize

    var supportsFilters: Bool { BrickSearchConfiguration.supportsFilters(algorithm: algorithm, mode: mode) }
    var supportsParity: Bool { BrickSearchConfiguration.supportsParity(algorithm: algorithm, mode: mode) }

    /// Entfernt beim Wechsel Einstellungen, die im neuen Verfahren nicht verfügbar sind.
    private func reconcileOptions() {
        if !BrickSearchConfiguration.supportsParallelism(algorithm: algorithm, mode: mode) { workers = 1 }
        if !supportsFilters { filters = .none }
    }
    var errorMessage: String?
    private(set) var rows: [BrickRow] = []
    var brickCount: Int { rows.count }
    var sortOrder = [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)] {
        didSet { sortRows() }
    }

    /// Sortiert numerisch; bei Gleichstand entscheiden a, b und c aufsteigend.
    private func sortRows() {
        let tieBreakers = [KeyPathComparator(\BrickRow.a), KeyPathComparator(\BrickRow.b), KeyPathComparator(\BrickRow.c)]
        rows.sort(using: sortOrder + tieBreakers)
    }
    private(set) var isScanning = false
    private(set) var resultDescription = ""

    /// Austauschbare Suche für deterministische Tests.
    typealias Search = @Sendable (RunProfile) async throws -> [Brick]

    @ObservationIgnored private let search: Search
    @ObservationIgnored private(set) var scanTask: Task<Void, Never>?
    @ObservationIgnored private var activeRunID: UUID?

    /// Erstellt das Modell mit der asynchronen Core-Suche oder einer Testfunktion.
    /// - Parameter search: Suche mit unveränderlichem Profil; unterstützt Task-Abbruch.
    init(search: @escaping Search = { profile in
        try await EulerCore.search(profile.configuration()).bricks
    }) {
        self.search = search
    }

    /// Erstellt aus den Eingabefeldern ein geprüftes Profil.
    /// - Returns: Ein gültiges Profil.
    /// - Throws: Ein Fehler bei ungültigen Zahlen oder Profileinstellungen.
    func makeProfile() throws -> RunProfile {
        guard let start = Int(startText.trimmingCharacters(in: .whitespacesAndNewlines)),
              let end = Int(endText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw ProfileError(message: "Start und Ende müssen ganze Zahlen sein.")
        }
        let profile = RunProfile(
            name: profileName, start: start, end: end, algorithm: algorithm, mode: mode, parity: parity,
            workers: workers, rangeSize: rangeSize, filters: filters
        )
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
            profileName = profile.name
            startText = String(profile.start)
            endText = String(profile.end)
            algorithm = profile.algorithm
            mode = profile.mode
            parity = profile.parity
            workers = profile.workers
            rangeSize = profile.rangeSize
            filters = profile.filters
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Startet die Suche mit einem unveränderlichen Abbild der aktuellen Einstellungen.
    func scan() {
        guard !isScanning else { return }
        let profile: RunProfile
        do {
            profile = try makeProfile()

        } catch {
            errorMessage = error.localizedDescription
            return
        }
        errorMessage = nil
        isScanning = true
        rows = []
        resultDescription = "\(profile.name): \(profile.start)…\(profile.end)"

        let runID = UUID()
        activeRunID = runID
        let search = self.search
        scanTask = Task { [weak self] in
            // Explizit außerhalb des MainActor rechnen und Abbruch weiterreichen.
            let worker = Task.detached(priority: .userInitiated) {
                try Task.checkCancellation()
                return try await search(profile)
            }
            do {
                let bricks = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                try Task.checkCancellation()
                guard let self, self.activeRunID == runID else { return }
                self.rows = bricks.map { BrickRow(brick: $0) }
                self.sortRows()
            } catch {
                guard let self, self.activeRunID == runID else { return }
                if error is CancellationError {
                    self.resultDescription = "Abgebrochen"
                } else {
                    self.errorMessage = error.localizedDescription
                }
            }
            guard let self, self.activeRunID == runID else { return }
            self.activeRunID = nil
            self.isScanning = false
            self.scanTask = nil
        }
    }

    /// Bricht die Berechnung kooperativ ab und verwirft das laufende Ergebnis.
    func stop() {
        guard activeRunID != nil else { return }
        activeRunID = nil
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        resultDescription = "Abgebrochen"
    }
}
