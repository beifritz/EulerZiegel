import os

/// Bereichsgröße und maximale Workerzahl der asynchronen Core-Suche.
struct RangeConfiguration: Sendable {
    /// Anzahl größter Kanten pro Arbeitsbereich.
    let rangeSize: Int
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    let maximumConcurrentTasks: Int

    /// Erstellt eine geprüfte Bereichskonfiguration.
    /// - Parameters:
    ///   - rangeSize: Positive Bereichsgröße.
    ///   - maximumConcurrentTasks: Positive maximale Workerzahl.
    /// - Throws: EulerCore.Error.invalidParallelConfiguration bei nicht positiven Werten.
    init(rangeSize: Int, maximumConcurrentTasks: Int) throws {
        guard rangeSize > 0, maximumConcurrentTasks > 0 else {
            throw EulerCore.Error.invalidParallelConfiguration
        }
        self.rangeSize = rangeSize
        self.maximumConcurrentTasks = maximumConcurrentTasks
    }
}

/// Ergebnis eines disjunkten Bereichs größter Kanten.
struct RangeResult: Sendable {
    let largestEdgeRange: ClosedRange<Edge>
    let bricks: [Brick]
    let sidePairCount: Int?
    let filterStatistics: EulerCore.FilterStatistics?

    init(largestEdgeRange: ClosedRange<Edge>, bricks: [Brick], sidePairCount: Int? = nil, filterStatistics: EulerCore.FilterStatistics? = nil) {
        self.largestEdgeRange = largestEdgeRange
        self.bricks = bricks
        self.sidePairCount = sidePairCount
        self.filterStatistics = filterStatistics
    }

    /// Dasselbe Ergebnis mit Filterstatistik.
    /// - Parameter statistics: Statistik des Bereichs.
    /// - Returns: Ergebnis mit gesetzter Statistik.
    func with(filterStatistics statistics: EulerCore.FilterStatistics) -> RangeResult {
        RangeResult(largestEdgeRange: largestEdgeRange, bricks: bricks, sidePairCount: sidePairCount, filterStatistics: statistics)
    }

    /// Dasselbe Ergebnis nur mit primitiven Ziegeln; Zählungen bleiben die der vollen Suche,
    /// eine vorhandene Filterstatistik zählt zusätzlich die verworfenen Ziegel.
    /// - Returns: Ergebnis mit gefilterten Ziegeln.
    func onlyPrimitive() -> RangeResult {
        let primitive = bricks.filter(\.isPrimitive)
        var statistics = filterStatistics
        statistics?.nonPrimitiveHits += bricks.count - primitive.count
        return RangeResult(largestEdgeRange: largestEdgeRange, bricks: primitive, sidePairCount: sidePairCount, filterStatistics: statistics)
    }
}

/// Berechnet einen Bereich größter Kanten.
typealias RangeWorker = @Sendable (ClosedRange<Edge>) async throws -> RangeResult

/// Verwaltet die begrenzte parallele Ausführung von Suchbereichen.
enum RangeExecutor {
    /// Erstellt die Folge abgeschlossener Bereiche.
    /// - Parameters:
    ///   - configuration: Suchgrenzen, Bereichsauswahl und Parallelisierung.
    ///   - makeWorker: Bereitet die Bereichsfunktion für diesen Lauf vor.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - signposter: Markiert Vorbereitung und Bereiche als Intervalle für Instruments.
    /// - Returns: Bereichsergebnisse in Abschlussreihenfolge.
    static func batches(_ configuration: EulerCore.Configuration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: EulerCore.Progress? = nil, signposter: OSSignposter? = nil) -> AsyncThrowingStream<EulerCore.Batch, any Error> {
        start(configuration, makeWorker: makeWorker, progress: progress, signposter: signposter).stream
    }

    /// Behält den Rechentask für direkten Abbruch auch während der Ergebnisverarbeitung.
    static func start(_ configuration: EulerCore.Configuration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: EulerCore.Progress? = nil, signposter: OSSignposter? = nil) -> (stream: AsyncThrowingStream<EulerCore.Batch, any Error>, task: Task<Void, Never>) {
        let (stream, continuation) = AsyncThrowingStream<EulerCore.Batch, any Error>.makeStream()
        let contract = configuration.contract
        let task = Task.detached(priority: .userInitiated) {
            progress?.started()
            do {
                try Task.checkCancellation()
                let preparation = signposter?.beginInterval("prepare", id: signposter?.makeSignpostID() ?? .exclusive,
                                                            "\(configuration.algorithm.rawValue)/\(configuration.mode.rawValue)")
                let worker = try makeWorker()
                if let preparation { signposter?.endInterval("prepare", preparation) }
                progress?.prepared()
                try await withThrowingTaskGroup(of: (result: RangeResult, elapsed: Duration).self) { group in
                    var ranges = configuration.workRanges.makeIterator()
                    func addRange() {
                        guard let range = ranges.next() else { return }
                        group.addTask {
                            // Ein vor Stop eingereihtes Paket kann erst nach dem Abbruch starten.
                            try Task.checkCancellation()
                            let interval = signposter?.beginInterval("range", id: signposter?.makeSignpostID() ?? .exclusive,
                                                                     "\(range.lowerBound)...\(range.upperBound)")
                            defer { if let interval { signposter?.endInterval("range", interval) } }
                            progress?.update(range: range, fraction: 0)
                            let clock = ContinuousClock()
                            let started = clock.now
                            let result = try await worker(range)
                            let elapsed = started.duration(to: clock.now)
                            progress?.update(range: range, fraction: 1)
                            return (result, elapsed)
                        }
                    }
                    for _ in 0..<min(configuration.workers, configuration.workRangeCount) {
                        addRange()
                    }
                    while let (result, elapsed) = try await group.next() {
                        try Task.checkCancellation()
                        progress?.finished(range: result.largestEdgeRange, elapsed: elapsed)
                        continuation.yield(EulerCore.Batch(edges: result.largestEdgeRange, bricks: result.bricks, tripletCount: result.sidePairCount, filterStatistics: result.filterStatistics, contract: contract,
                                                             elapsed: elapsed))
                        addRange()
                    }
                }
                try Task.checkCancellation()
                progress?.ended()
                continuation.finish()
            } catch {
                progress?.ended()
                continuation.finish(throwing: error)
            }
        }
        continuation.onTermination = { _ in task.cancel() }
        return (stream, task)
    }
}
