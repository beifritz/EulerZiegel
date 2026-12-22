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

    /// Sichert die noch fehlenden Teile der gehaltenen Aussagen als neuen Lauf (F3).
    ///
    /// Jede Aussage wird auf die Lücken der aktuellen Abdeckung zugeschnitten. Was ein anderes
    /// Fenster oder ein CLI-Prozess inzwischen abgelegt hat, bleibt unverändert.
    /// - Parameters:
    ///   - store: Geöffnete Ablage.
    ///   - seconds: Aktive Dauer des Laufs ohne Pausen.
    ///   - complete: Ob der Lauf alle gewählten Bereiche berechnet hat; sonst Status `cancelled`.
    /// - Returns: Der gesicherte Lauf; nil, wenn nichts fehlte (dann entsteht kein Lauf-Eintrag).
    /// - Throws: Lese- und Schreibfehler. Nach einem Schreibfehler, etwa weil ein anderer Prozess
    ///   zwischen Lesen und Schreiben ablegte, steht der Lauf mit Status `failed` in der Ablage.
    @discardableResult
    func save(to store: SQLiteStore, seconds: Double, complete: Bool) throws -> SearchRun? {
        let coverage = try store.coverage(for: configuration.contract)
        let pieces = StoredSearch.joinedAdjacent(batches).flatMap { Self.pieces(of: $0, missingIn: coverage) }
        guard !pieces.isEmpty else { return nil }
        let run = SearchRun(profileName: profileName, contract: configuration.contract, startedAt: startedAt,
                            execution: execution)
        try store.begin(run)
        do {
            for piece in pieces {
                try store.record(edges: piece.edges, bricks: piece.bricks, seconds: piece.seconds, run: run.id)
            }
        } catch {
            return try store.complete(run, seconds: seconds, failure: error)
        }
        try store.finish(run: run.id, seconds: seconds, status: complete ? .finished : .cancelled)
        return try store.runs().first { $0.id == run.id }
    }

    /// Schneidet eine Aussage auf die Lücken der Abdeckung zu (Eigenschaft „in a teilbar“).
    ///
    /// Ein Stück behält die Ziegel mit `a` in seinem Bereich und erhält die Rechenzeit
    /// anteilig nach Kanten.
    /// - Parameters:
    ///   - batch: Gehaltene Aussage.
    ///   - coverage: Abdeckung der Reihe beim Sichern.
    /// - Returns: Stücke aufsteigend; leer, wenn die Aussage schon ganz abgedeckt ist.
    static func pieces(of batch: EulerCore.Batch, missingIn coverage: EulerCore.Coverage)
        -> [(edges: ClosedRange<Edge>, bricks: [Brick], seconds: Double)] {
        var gaps: [ClosedRange<Edge>] = []
        var next = batch.edges.lowerBound
        for covered in coverage.ranges where covered.upperBound >= next {
            guard covered.lowerBound <= batch.edges.upperBound else { break }
            if next < covered.lowerBound { gaps.append(next...(covered.lowerBound - 1)) }
            next = covered.upperBound + 1
        }
        if next <= batch.edges.upperBound { gaps.append(next...batch.edges.upperBound) }
        let seconds = batch.elapsed.inSeconds
        return gaps.map { gap in
            (gap, batch.bricks.filter { gap.contains($0.a) },
             seconds * Double(gap.count) / Double(batch.edges.count))
        }
    }
}
