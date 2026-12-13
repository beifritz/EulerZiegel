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
    /// - Throws: BrickSearchError.invalidParallelConfiguration bei nicht positiven Werten.
    init(rangeSize: Int, maximumConcurrentTasks: Int) throws {
        guard rangeSize > 0, maximumConcurrentTasks > 0 else {
            throw BrickSearchError.invalidParallelConfiguration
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
    let filterStatistics: BrickSearchFilterStatistics?

    init(largestEdgeRange: ClosedRange<Edge>, bricks: [Brick], sidePairCount: Int? = nil, filterStatistics: BrickSearchFilterStatistics? = nil) {
        self.largestEdgeRange = largestEdgeRange
        self.bricks = bricks
        self.sidePairCount = sidePairCount
        self.filterStatistics = filterStatistics
    }

    /// Dasselbe Ergebnis mit Filterstatistik.
    /// - Parameter statistics: Statistik des Bereichs.
    /// - Returns: Ergebnis mit gesetzter Statistik.
    func with(filterStatistics statistics: BrickSearchFilterStatistics?) -> RangeResult {
        RangeResult(largestEdgeRange: largestEdgeRange, bricks: bricks, sidePairCount: sidePairCount, filterStatistics: statistics)
    }
}

/// Berechnet einen Bereich größter Kanten.
typealias RangeWorker = @Sendable (ClosedRange<Edge>) async throws -> RangeResult

/// Verwaltet die begrenzte parallele Ausführung von Suchbereichen.
enum RangeExecutor {
    /// Erstellt die Folge abgeschlossener Bereiche.
    /// - Parameters:
    ///   - configuration: Suchgrenzen und Parallelisierung.
    ///   - makeWorker: Bereitet die Bereichsfunktion für diesen Lauf vor.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - signposter: Markiert Vorbereitung und Bereiche als Intervalle für Instruments.
    /// - Returns: Bereichsergebnisse in Abschlussreihenfolge.
    static func batches(_ configuration: BrickSearchConfiguration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: BrickSearchProgress? = nil, signposter: OSSignposter? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        AsyncThrowingStream { continuation in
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
                    try await withThrowingTaskGroup(of: RangeResult.self) { group in
                        var next = configuration.edges.lowerBound
                        let upper = configuration.edges.upperBound
                        var hasMore = true
                        func addRange() {
                            guard hasMore else { return }
                            let end = next + min(configuration.rangeSize - 1, upper - next)
                            let range = next...end
                            if end == upper { hasMore = false } else { next = end + 1 }
                            group.addTask {
                                let interval = signposter?.beginInterval("range", id: signposter?.makeSignpostID() ?? .exclusive,
                                                                         "\(range.lowerBound)...\(range.upperBound)")
                                defer { if let interval { signposter?.endInterval("range", interval) } }
                                let result = try await worker(range)
                                progress?.update(range: range, fraction: 1)
                                return result
                            }
                        }
                        for _ in 0..<min(configuration.workers, upper - next + 1) {
                            guard hasMore else { break }
                            addRange()
                        }
                        while let result = try await group.next() {
                            try Task.checkCancellation()
                            progress?.finished(range: result.largestEdgeRange)
                            continuation.yield(BrickSearchBatch(edges: result.largestEdgeRange, bricks: result.bricks, tripletCount: result.sidePairCount, filterStatistics: result.filterStatistics, contract: contract))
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
        }
    }
}
