/// Bereichsgröße und maximale Workerzahl der asynchronen Core-Suche.
struct RangeConfiguration: Sendable {
    /// Anzahl größter Kanten pro Arbeitsbereich.
    let rangeSize: Int
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    let maximumConcurrentTasks: Int

    /// Erstellt eine geprüfte Bereichskonfiguration.
    /// - Parameters:
    ///   - rangeSize: Positive Bereichsgröße.
    ///   - maximumConcurrentTasks: Positive Workerzahl; 1 verarbeitet Bereiche direkt.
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
    let largestEdgeRange: ClosedRange<Int>
    let bricks: [Brick]
    let sidePairCount: Int

    init(largestEdgeRange: ClosedRange<Int>, bricks: [Brick], sidePairCount: Int = 0) {
        self.largestEdgeRange = largestEdgeRange
        self.bricks = bricks
        self.sidePairCount = sidePairCount
    }
}

/// Bereichsergebnisse in Abschlussreihenfolge innerhalb jeder begrenzten Gruppe.
/// Ein Iterator führt jeweils höchstens eine Gruppe aus; bei vorzeitigem Ende
/// bleiben keine Hintergrundaufgaben zurück. Iteratoren sind unabhängig.
struct RangeResults: AsyncSequence, Sendable {
    typealias Element = RangeResult
    typealias Worker = @Sendable (ClosedRange<Int>) async throws -> RangeResult
    let edges: ClosedRange<Int>
    let parallel: RangeConfiguration
    let makeWorker: @Sendable () throws -> Worker

    struct AsyncIterator: AsyncIteratorProtocol {
        let edges: ClosedRange<Int>
        let parallel: RangeConfiguration
        let makeWorker: @Sendable () throws -> Worker
        var worker: Worker?
        var nextEdge: Int?
        var pending: [RangeResult] = []
        var pendingIndex = 0

        mutating func next() async throws -> RangeResult? {
            try Task.checkCancellation()
            if pendingIndex < pending.count {
                defer { pendingIndex += 1 }
                return pending[pendingIndex]
            }
            // Die ausgegebene Gruppe vor der nächsten Berechnung und am Ende freigeben.
            pending = []
            pendingIndex = 0
            guard var start = nextEdge else { return nil }
            if worker == nil { worker = try makeWorker() }
            guard let execute = worker else { return nil }
            let upper = edges.upperBound
            if parallel.maximumConcurrentTasks == 1 {
                let end = start + Swift.min(parallel.rangeSize - 1, upper - start)
                nextEdge = end == upper ? nil : end + 1
                let result = try await execute(start...end)
                try Task.checkCancellation()
                return result
            }
            var ranges: [ClosedRange<Int>] = []
            while ranges.count < parallel.maximumConcurrentTasks {
                let end = start + Swift.min(parallel.rangeSize - 1, upper - start)
                ranges.append(start...end)
                if end == upper { nextEdge = nil; break }
                start = end + 1
                nextEdge = start
            }
            pending = try await withThrowingTaskGroup(of: RangeResult.self) { group in
                for range in ranges {
                    group.addTask {
                        try await execute(range)
                    }
                }
                var results: [RangeResult] = []
                for try await result in group { results.append(result) }
                return results
            }
            try Task.checkCancellation()
            pendingIndex = 1
            return pending.first
        }
    }

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(edges: edges, parallel: parallel, makeWorker: makeWorker, nextEdge: edges.lowerBound)
    }
}

/// Wählt die Bereichsfunktion; Vorbereitungen erfolgen einmal bei erster Nachfrage.
/// - Parameters:
///   - configuration: Globale Suchgrenzen, Verfahren, Modus und Filter.
///   - parallel: Bereichsgröße und Workerlimit.
/// - Returns: Nachfragegesteuerte Teilbereiche mit gemeinsamem Abbruchverhalten.
func searchRanges(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration) -> RangeResults {
    if configuration.mode == .sidePairs {
        return sidePairRanges(configuration, parallel: parallel)
    }
    return RangeResults(edges: configuration.edges, parallel: parallel) {
        try Task.checkCancellation()
        switch configuration.algorithm {
        case .euclid:
            let prepared = try EuclidBrickScanner.prepare(
                aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound,
                filters: configuration.filters, checkCancellation: { try Task.checkCancellation() }
            )
            return { range in
                try EuclidBrickScanner.scan(prepared, largestEdges: range,
                                           checkCancellation: { try Task.checkCancellation() })
            }
        case .bruteForce:
            return { range in
                let bricks = try BruteForceBrickScanner.scan(
                    from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                    filters: configuration.filters, largestEdges: range,
                    checkCancellation: { try Task.checkCancellation() }
                )
                return RangeResult(largestEdgeRange: range, bricks: bricks)
            }
        }
    }
}

/// Sammelt Ergebnisse und Counts disjunkter Bereiche.
/// - Parameters:
///   - configuration: Globaler Suchbereich und Verfahren.
///   - parallel: Bereichsgröße und maximale Workerzahl.
/// - Returns: Sortierte Ziegel und Seitenpaaranzahl einschließlich Skalierungen.
/// - Throws: CancellationError bei Task-Abbruch.
func searchParallelWithCounts(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration) async throws -> BrickScanResult {
    var bricks: [Brick] = []
    var count = 0
    for try await result in searchRanges(configuration, parallel: parallel) {
        bricks.append(contentsOf: result.bricks)
        count += result.sidePairCount
    }
    try Task.checkCancellation()
    return BrickScanResult(bricks: bricks.sorted(), tripletCount: configuration.mode == .direct && configuration.algorithm == .bruteForce ? nil : count)
}
