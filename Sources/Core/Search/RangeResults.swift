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
    let largestEdgeRange: ClosedRange<Edge>
    let bricks: [Brick]
    let sidePairCount: Int

    init(largestEdgeRange: ClosedRange<Edge>, bricks: [Brick], sidePairCount: Int = 0) {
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
    typealias Worker = @Sendable (ClosedRange<Edge>) async throws -> RangeResult
    let edges: ClosedRange<Edge>
    let parallel: RangeConfiguration
    let makeWorker: @Sendable () throws -> Worker

    struct AsyncIterator: AsyncIteratorProtocol {
        let edges: ClosedRange<Edge>
        let parallel: RangeConfiguration
        let makeWorker: @Sendable () throws -> Worker
        var worker: Worker?
        var nextEdge: Edge?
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
            var ranges: [ClosedRange<Edge>] = []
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
