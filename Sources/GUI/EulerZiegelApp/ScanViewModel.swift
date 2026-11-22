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
    var strategy: RunProfile.Strategy = .sidePair {
        didSet {
            if strategy != .sidePair {
                workers = 1
                generator = .mn
                filters = .none
            }
        }
    }
    var generator: RunProfile.Generator = .mn {
        didSet { if generator == .mn { filters = .none } }
    }
    var filters: RunProfile.Filters = .none
    var parity: RunProfile.Parity = .oddStride
    private var workers = RunProfile.defaultWorkers
    private var rangeSize = RunProfile.defaultRangeSize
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
        try await EulerCore.runScanAsync(
            from: profile.start, to: profile.end, algorithm: profile.coreAlgorithm,
            parallel: profile.parallelConfiguration()
        )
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
            name: profileName, start: start, end: end, strategy: strategy, parity: parity,
            workers: workers, rangeSize: rangeSize, generator: generator, filters: filters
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
            strategy = profile.strategy
            parity = profile.parity
            workers = profile.workers
            rangeSize = profile.rangeSize
            generator = profile.generator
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
            guard profile.end <= EulerCore.maximumEdge else {
                throw ProfileError(message: "Die maximale Kante ist \(EulerCore.maximumEdge).")
            }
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
