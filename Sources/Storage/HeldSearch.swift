import EulerZiegelCore
import Foundation

/// Ungesicherter Suchlauf: hält berechnete Aussagen im Arbeitsspeicher, bis sie gesichert
/// oder verworfen werden (Entwurf Paketraster, F5).
///
/// Der Lauf-Eintrag entsteht erst beim Sichern; ein verworfener Lauf hinterlässt nichts in
/// der Ablage. Die Paketgröße bleibt Ausführungsparameter, angrenzende Batches werden beim
/// Sichern zu Bereichen vereinigt. Ein Lauf lässt sich vor dem Sichern um weitere Bereiche
/// derselben Reihe erweitern.
struct HeldSearch: Sendable {
    /// Auf eine Lücke zugeschnittenes Stück einer Aussage: Bereich, Funde und anteilige Rechenzeit.
    typealias Piece = (edges: ClosedRange<Edge>, bricks: [Brick], seconds: Double)

    /// Profilname für die Laufdaten.
    let profileName: String
    /// Zuletzt ausgeführte Konfiguration; liefert den Suchvertrag des Laufs. Eine Erweiterung
    /// ersetzt sie durch dieselbe Reihe mit neuer Auswahl und gegebenenfalls höherer Obergrenze.
    private(set) var configuration: EulerCore.Configuration
    /// Ausführungsparameter einschließlich Add-ons; die Auswahl umfasst alle Teile des Laufs.
    private(set) var execution: SearchRun.Execution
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

    /// Berechnete Bereiche, angrenzende vereinigt.
    var coverage: EulerCore.Coverage {
        // Batches eines Laufs überschneiden sich nicht; die Vereinigung kann daher nicht scheitern.
        (try? EulerCore.Coverage(Self.joined(batches.map(\.edges)))) ?? EulerCore.Coverage()
    }

    /// Hält eine berechnete Aussage.
    /// - Parameter batch: Batch dieses Laufs.
    /// - Precondition: Dieselbe Reihe (Suchweg, Optionen, Untergrenze) wie die Konfiguration.
    mutating func add(_ batch: EulerCore.Batch) {
        precondition(batch.contract.series == configuration.contract.series)
        batches.append(batch)
    }

    /// Erweitert den Lauf um eine weitere Auswahl derselben Reihe (M3, F4).
    /// - Parameter addition: Konfiguration der zusätzlich zu rechnenden Bereiche.
    /// - Precondition: Dieselbe Reihe wie bisher.
    mutating func extend(to addition: EulerCore.Configuration) {
        precondition(addition.contract.series == configuration.contract.series)
        configuration = addition
        execution = .init(workers: addition.workers, rangeSize: addition.rangeSize,
                          selection: Self.joined(execution.selection + addition.selection), addOns: execution.addOns,
                          priority: addition.priority)
    }

    /// Ordnet Bereiche und vereinigt überlappende oder direkt angrenzende.
    static func joined(_ ranges: [ClosedRange<Edge>]) -> [ClosedRange<Edge>] {
        var result: [ClosedRange<Edge>] = []
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = result.last, range.lowerBound <= last.upperBound + 1 {
                result[result.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                result.append(range)
            }
        }
        return result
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
        // Erst zuschneiden, dann vereinigen: Batches einer Erweiterung tragen eine andere
        // Obergrenze im Vertrag und lassen sich nicht mit `Batch.joined` verbinden.
        // Je vereinigtem Stück auch die zugeschnittenen Teile als Paketzeiten (`package_times`).
        var pieces: [Piece] = []
        var packages: [[SQLiteStore.PackageTime]] = []
        for piece in batches.sorted(by: { $0.edges.lowerBound < $1.edges.lowerBound })
            .flatMap({ Self.pieces(of: $0, missingIn: coverage) }) {
            let package = SQLiteStore.PackageTime(edges: piece.edges, seconds: piece.seconds, bricks: piece.bricks.count)
            if let last = pieces.last, last.edges.upperBound + 1 == piece.edges.lowerBound {
                pieces[pieces.count - 1] = (last.edges.lowerBound...piece.edges.upperBound,
                                            last.bricks + piece.bricks, last.seconds + piece.seconds)
                packages[packages.count - 1].append(package)
            } else {
                pieces.append(piece)
                packages.append([package])
            }
        }
        guard !pieces.isEmpty else { return nil }
        let run = SearchRun(profileName: profileName, contract: configuration.contract, startedAt: startedAt,
                            execution: execution)
        try store.begin(run)
        do {
            for (piece, packages) in zip(pieces, packages) {
                try store.record(edges: piece.edges, bricks: piece.bricks, seconds: piece.seconds, run: run.id,
                                 packages: packages)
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
    static func pieces(of batch: EulerCore.Batch, missingIn coverage: EulerCore.Coverage) -> [Piece] {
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
