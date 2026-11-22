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
    let parallel: BrickScanParallelConfiguration
    let makeWorker: @Sendable () throws -> Worker

    struct AsyncIterator: AsyncIteratorProtocol {
        let edges: ClosedRange<Int>
        let parallel: BrickScanParallelConfiguration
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
