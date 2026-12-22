import EulerZiegelCore
import Foundation

/// Ungesicherter Suchlauf: hält berechnete Aussagen im Arbeitsspeicher, bis sie gesichert
/// oder verworfen werden (Entwurf Paketraster, F5).
///
/// Der Lauf-Eintrag entsteht erst beim Sichern; ein verworfener Lauf hinterlässt nichts in
/// der Ablage. Die Paketgröße bleibt Ausführungsparameter, angrenzende Batches werden beim
/// Sichern zu Bereichen vereinigt.
struct HeldSearch: Sendable {
    /// Profilname für die Laufdaten.
    let profileName: String
    /// Ausgeführte Konfiguration; liefert Suchvertrag und Ausführungsparameter.
    let configuration: EulerCore.Configuration
    /// Ausführungsparameter einschließlich Add-ons.
    let execution: SearchRun.Execution
    /// Startzeitpunkt des Laufs.
    let startedAt: Date
    /// Berechnete Aussagen in der Reihenfolge ihres Eingangs.
    private(set) var batches: [EulerCore.Batch] = []

    /// Beginnt einen ungesicherten Lauf.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - configuration: Ausgeführte Konfiguration.
    ///   - addOns: Verwendete Add-on-Einstellungen.
    ///   - startedAt: Startzeitpunkt.
    init(profileName: String, configuration: EulerCore.Configuration, addOns: EulerCore.AddOns, startedAt: Date = .now) {
        self.profileName = profileName
        self.configuration = configuration
        execution = .init(configuration: configuration, addOns: addOns)
        self.startedAt = startedAt
    }

    /// Ob noch keine Aussage vorliegt.
    var isEmpty: Bool { batches.isEmpty }

    /// Anzahl berechneter Kanten.
    var edgeCount: Int { batches.reduce(0) { $0 + $1.edges.count } }

    /// Hält eine berechnete Aussage.
    /// - Parameter batch: Batch dieses Laufs.
    /// - Precondition: Gleicher Suchvertrag wie die Konfiguration.
    mutating func add(_ batch: EulerCore.Batch) {
        precondition(batch.contract == configuration.contract)
        batches.append(batch)
    }

    /// Sichert alle gehaltenen Aussagen als neuen Lauf.
    ///
    /// Überschneidet sich eine Aussage mit der Abdeckung der Reihe, wird nichts geschrieben.
    /// - Parameters:
    ///   - store: Geöffnete Ablage.
    ///   - seconds: Aktive Dauer des Laufs ohne Pausen.
    ///   - complete: Ob der Lauf alle gewählten Bereiche berechnet hat; sonst Status `cancelled`.
    /// - Returns: Der gesicherte Lauf; nil ohne Aussagen.
    /// - Throws: `StoreError.overlappingRange` bei schon abgedeckten Bereichen, sonst Schreibfehler.
    ///   Nach einem Schreibfehler steht der Lauf mit Status `failed` in der Ablage.
    @discardableResult
    func save(to store: SQLiteStore, seconds: Double, complete: Bool) throws -> SearchRun? {
        guard !batches.isEmpty else { return nil }
        let groups = StoredSearch.joinedAdjacent(batches)
        let coverage = try store.coverage(for: configuration.contract).ranges
        for group in groups {
            if let covered = coverage.first(where: { $0.overlaps(group.edges) }) {
                throw EulerCore.StoreError.overlappingRange(covered.clamped(to: group.edges))
            }
        }
        let run = SearchRun(profileName: profileName, contract: configuration.contract, startedAt: startedAt,
                            execution: execution)
        try store.begin(run)
        do {
            for group in groups { try store.record(group, run: run.id) }
        } catch {
            return try store.complete(run, seconds: seconds, failure: error)
        }
        try store.finish(run: run.id, seconds: seconds, status: complete ? .finished : .cancelled)
        return try store.runs().first { $0.id == run.id }
    }
}
