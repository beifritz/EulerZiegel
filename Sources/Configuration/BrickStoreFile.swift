import EulerZiegelCore
import Foundation

/// Ergebnisablage als JSON-Datei für genau eine Ergebnisreihe.
///
/// Legt Läufe, abgeschlossene Bereiche und deren primitive Ziegel ab und schreibt
/// nach jeder Änderung die ganze Datei atomar. Für einen Schreiber gedacht.
struct BrickStoreFile: BrickSearchStore {
    /// Abgelegter Bereich mit Laufverweis und primitiven Ziegeln `[a, b, c]`.
    struct Range: Codable, Equatable {
        let start: Edge
        let end: Edge
        let run: UUID
        let bricks: [[Edge]]
    }

    /// Dateiinhalt.
    struct Content: Codable, Equatable {
        /// Ergebnisreihe, z. B. `euclid/side-pairs generator=mn ab 1`.
        var series: String
        var runs: [BrickSearchRun]
        var ranges: [Range]
    }

    let url: URL
    private(set) var content: Content?

    /// Öffnet eine vorhandene Ablage oder bereitet eine neue vor; geschrieben wird erst bei `begin`.
    /// - Parameter url: Pfad der JSON-Datei.
    /// - Throws: Lese-, Format- oder Konsistenzfehler einer vorhandenen Datei.
    init(url: URL) throws {
        self.url = url
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let content = try JSONDecoder.store.decode(Content.self, from: Data(contentsOf: url))
        try Self.check(content)
        self.content = content
    }

    /// Prüft Laufverweise, Bereichsgrenzen und Ziegel einer gelesenen Datei.
    private static func check(_ content: Content) throws {
        let runs = Set(content.runs.map(\.id))
        guard runs.count == content.runs.count else { throw BrickSearchStoreError.inconsistent("doppelte Laufkennung") }
        for run in content.runs where run.contract.series != content.series {
            throw BrickSearchStoreError.inconsistent("Lauf \(run.id.uuidString) gehört zu \(run.contract.series)")
        }
        _ = try BrickSearchCoverage(content.ranges.map { range in
            guard range.start <= range.end else { throw BrickSearchStoreError.inconsistent("Bereich \(range.start)...\(range.end)") }
            guard runs.contains(range.run) else { throw BrickSearchStoreError.unknownRun(range.run) }
            for edges in range.bricks {
                guard edges.count == 3, let brick = Brick(a: edges[0], b: edges[1], c: edges[2]),
                      [brick.a, brick.b, brick.c] == edges, brick.isPrimitive,
                      (range.start...range.end).contains(brick.a) else {
                    throw BrickSearchStoreError.inconsistent("Ziegel \(edges) in \(range.start)...\(range.end)")
                }
            }
            return range.start...range.end
        })
    }

    func coverage(for contract: BrickSearchContract) throws -> BrickSearchCoverage {
        guard let content else { return BrickSearchCoverage() }
        guard content.series == contract.series else {
            throw BrickSearchStoreError.incompatibleContract(stored: content.series, requested: contract.series)
        }
        return try BrickSearchCoverage(content.ranges.map { $0.start...$0.end })
    }

    mutating func begin(_ run: BrickSearchRun) throws {
        var content = content ?? Content(series: run.contract.series, runs: [], ranges: [])
        guard content.series == run.contract.series else {
            throw BrickSearchStoreError.incompatibleContract(stored: content.series, requested: run.contract.series)
        }
        content.runs.append(run)
        try write(content)
    }

    mutating func record(_ batch: BrickSearchBatch, run: UUID) throws {
        guard var content, content.runs.contains(where: { $0.id == run }) else { throw BrickSearchStoreError.unknownRun(run) }
        var coverage = try BrickSearchCoverage(content.ranges.map { $0.start...$0.end })
        try coverage.insert(batch.edges)
        let bricks = batch.bricks.filter(\.isPrimitive).sorted().map { [$0.a, $0.b, $0.c] }
        content.ranges.append(Range(start: batch.edges.lowerBound, end: batch.edges.upperBound, run: run, bricks: bricks))
        content.ranges.sort { $0.start < $1.start }
        try write(content)
    }

    mutating func finish(run: UUID, seconds: Double, status: BrickSearchRunStatus) throws {
        guard var content, let index = content.runs.firstIndex(where: { $0.id == run }) else {
            throw BrickSearchStoreError.unknownRun(run)
        }
        content.runs[index].seconds = seconds
        content.runs[index].status = status
        try write(content)
    }

    /// Alle abgelegten primitiven Ziegel, aufsteigend.
    var bricks: [Brick] {
        (content?.ranges ?? []).flatMap { range in range.bricks.compactMap { Brick(a: $0[0], b: $0[1], c: $0[2]) } }.sorted()
    }

    private mutating func write(_ content: Content) throws {
        try JSONEncoder.store.encode(content).write(to: url, options: .atomic)
        self.content = content
    }
}

private extension JSONEncoder {
    /// Stabile, lesbare Ausgabe mit ISO-8601-Zeitpunkten.
    static var store: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var store: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

/// Gemeinsamer Ablauf einer Suche mit Ergebnisablage für CLI und GUI.
///
/// Rechnet nur die fehlenden Bereiche, legt jeden gelieferten Batch sofort ab und
/// schließt den Lauf mit Dauer und Status ab; abgebrochene Läufe lassen sich fortsetzen.
struct StoredSearch {
    /// Ablage, für die gesucht wird.
    private(set) var store: BrickStoreFile
    /// Vollständige Konfiguration des Laufs.
    let configuration: BrickSearchConfiguration
    /// Bereits vor dem Lauf abgedeckte Bereiche.
    let coverage: BrickSearchCoverage
    /// Konfiguration nur der fehlenden Bereiche; nil, wenn nichts fehlt.
    let remaining: BrickSearchConfiguration?

    /// Lädt die Ablage und bestimmt die fehlenden Bereiche.
    /// - Parameters:
    ///   - url: Pfad der Ablage.
    ///   - configuration: Gewünschte Suche; ihre Auswahl begrenzt die Bereiche.
    /// - Throws: Lese-, Konsistenz- oder Vertragsfehler.
    init(url: URL, configuration: BrickSearchConfiguration) throws {
        store = try BrickStoreFile(url: url)
        self.configuration = configuration
        coverage = try store.coverage(for: configuration.contract)
        remaining = try configuration.remaining(after: coverage)
    }

    /// Fehlende Bereiche vor dem Lauf.
    var missing: [ClosedRange<Edge>] { remaining?.selection ?? [] }

    /// Führt die Suche für die fehlenden Bereiche aus und legt jeden Batch ab.
    /// - Parameters:
    ///   - profileName: Profilname für die Laufdaten.
    ///   - addOns: Add-on-Einstellungen; Fortschritt sollte zu `remaining` passen.
    ///   - deliver: Erhält jeden abgelegten Batch, z. B. für Ausgabe und Zählung.
    /// - Returns: Abgeschlossener Lauf; nil, wenn nichts fehlte.
    /// - Throws: Such-, Abbruch- oder Schreibfehler; der Lauf ist dann bereits mit Status abgeschlossen.
    @discardableResult
    mutating func run(profileName: String, addOns: BrickSearchAddOns,
                      deliver: (BrickSearchBatch) async throws -> Void) async throws -> BrickSearchRun? {
        guard let remaining else { return nil }
        let run = BrickSearchRun(profileName: profileName, contract: remaining.contract)
        try store.begin(run)
        let clock = ContinuousClock()
        let started = clock.now
        func seconds() -> Double {
            let duration = started.duration(to: clock.now)
            return Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        }
        do {
            for try await batch in EulerCore.batches(remaining, addOns: addOns) {
                try store.record(batch, run: run.id)
                try await deliver(batch)
            }
            try Task.checkCancellation()
            try store.finish(run: run.id, seconds: seconds(), status: .finished)
        } catch {
            try? store.finish(run: run.id, seconds: seconds(), status: error is CancellationError ? .cancelled : .failed)
            throw error
        }
        return store.content?.runs.first { $0.id == run.id }
    }
}
