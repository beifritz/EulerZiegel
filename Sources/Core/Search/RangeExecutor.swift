import os

/// Paketgröße, maximale Workerzahl, Liefertakt und Priorität der asynchronen Core-Suche.
struct RangeConfiguration: Sendable {
    /// Anzahl größter Kanten pro Arbeitsbereich.
    let rangeSize: Int
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    let maximumConcurrentTasks: Int
    /// Höchstdauer eines Teilstücks, wenn eine `RunControl` die Vergabe steuert.
    let tick: Duration
    /// Task-Priorität der Rechentasks.
    let priority: EulerCore.Priority

    /// Erstellt eine geprüfte Bereichskonfiguration.
    /// - Parameters:
    ///   - rangeSize: Positive Paketgröße.
    ///   - maximumConcurrentTasks: Positive maximale Workerzahl.
    ///   - tick: Positiver Liefertakt.
    ///   - priority: Task-Priorität der Rechentasks.
    /// - Throws: EulerCore.Error.invalidParallelConfiguration bei nicht positiven Werten.
    init(rangeSize: Int, maximumConcurrentTasks: Int, tick: Duration = .seconds(1), priority: EulerCore.Priority = .foreground) throws {
        guard rangeSize > 0, maximumConcurrentTasks > 0, tick > .zero else {
            throw EulerCore.Error.invalidParallelConfiguration
        }
        self.rangeSize = rangeSize
        self.maximumConcurrentTasks = maximumConcurrentTasks
        self.tick = tick
        self.priority = priority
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
    ///   - control: Vergibt Teilstücke im Liefertakt und sperrt die Vergabe bis zur Fortsetzung.
    ///     Ohne Steuerung liefert jedes Paket genau einen Batch.
    /// - Returns: Bereichsergebnisse in Abschlussreihenfolge und Rechentask für den direkten Abbruch.
    static func start(_ configuration: EulerCore.Configuration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: EulerCore.Progress? = nil, signposter: OSSignposter? = nil, control: EulerCore.RunControl? = nil) -> (stream: AsyncThrowingStream<EulerCore.Batch, any Error>, task: Task<Void, Never>) {
        let (stream, continuation) = AsyncThrowingStream<EulerCore.Batch, any Error>.makeStream()
        let contract = configuration.contract
        // Gruppentasks erben die Priorität des Rechentasks.
        let task = Task.detached(priority: configuration.priority.taskPriority) {
            progress?.started(control: control)
            do {
                try Task.checkCancellation()
                let preparation = signposter?.beginInterval("prepare", id: signposter?.makeSignpostID() ?? .exclusive,
                                                            "\(configuration.algorithm.rawValue)/\(configuration.mode.rawValue)")
                let worker = try makeWorker()
                if let preparation { signposter?.endInterval("prepare", preparation) }
                progress?.prepared()
                if let control {
                    try await runSliced(configuration, worker: worker, contract: contract, progress: progress,
                                        signposter: signposter, control: control, continuation: continuation)
                } else {
                    try await withThrowingTaskGroup(of: (result: RangeResult, elapsed: Duration).self) { group in
                        var ranges = configuration.workRanges.makeIterator()
                        var next = ranges.next()
                        var active = 0
                        while true {
                            try Task.checkCancellation()
                            while active < configuration.workers, let range = next {
                                active += 1
                                next = ranges.next()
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
                            guard let (result, elapsed) = try await group.next() else { break }
                            active -= 1
                            try Task.checkCancellation()
                            progress?.finished(range: result.largestEdgeRange, elapsed: elapsed)
                            continuation.yield(EulerCore.Batch(edges: result.largestEdgeRange, bricks: result.bricks, tripletCount: result.sidePairCount, filterStatistics: result.filterStatistics, contract: contract,
                                                                 elapsed: elapsed))
                        }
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

    /// Teilstück eines Pakets mit der für die Fortsetzung gelernten Aufrufgröße.
    private struct Slice: Sendable {
        let original: ClosedRange<Edge>
        let result: RangeResult
        let elapsed: Duration
        let chunk: Int
    }

    /// Liefert Pakete in Teilstücken von höchstens etwa einem Takt.
    ///
    /// Jedes Teilstück wird über `control` einzeln vergeben, damit eine Pause nach dem
    /// laufenden Teilstück greift. Ein Worker beginnt mit einer Kante je Aufruf und
    /// verdoppelt die Aufrufgröße, solange ein Aufruf kürzer als ein Viertel Takt ist.
    /// So bleiben die festen Kosten je Aufruf (bei Euklid rund 1 ms) klein.
    /// Fortsetzungen begonnener Pakete haben Vorrang vor neuen Paketen.
    private static func runSliced(_ configuration: EulerCore.Configuration, worker: @escaping RangeWorker,
                                  contract: EulerCore.Contract, progress: EulerCore.Progress?,
                                  signposter: OSSignposter?, control: EulerCore.RunControl,
                                  continuation: AsyncThrowingStream<EulerCore.Batch, any Error>.Continuation) async throws {
        let tick = configuration.parallel.tick
        try await withThrowingTaskGroup(of: Slice?.self) { group in
            var ranges = configuration.workRanges.makeIterator()
            var upcoming = ranges.next()
            var continuations: [(original: ClosedRange<Edge>, from: Edge, chunk: Int)] = []
            var times: [Edge: Duration] = [:]
            var active = 0
            var waiting = false

            func submit(_ original: ClosedRange<Edge>, from first: Edge, chunk initial: Int) {
                group.addTask {
                    try Task.checkCancellation()
                    let interval = signposter?.beginInterval("range", id: signposter?.makeSignpostID() ?? .exclusive,
                                                             "\(first)...\(original.upperBound)")
                    defer { if let interval { signposter?.endInterval("range", interval) } }
                    if first == original.lowerBound { progress?.update(range: original, fraction: 0) }
                    let clock = ContinuousClock()
                    let start = clock.now
                    var chunk = initial
                    var lower = first
                    var upper = first
                    var bricks: [Brick] = []
                    var pairs: Int?
                    var statistics: EulerCore.FilterStatistics?
                    while true {
                        try Task.checkCancellation()
                        upper = original.upperBound - lower < chunk ? original.upperBound : lower + chunk - 1
                        let call = clock.now
                        let part = try await worker(lower...upper)
                        if call.duration(to: clock.now) * 4 < tick { chunk = min(chunk * 2, original.count) }
                        bricks += part.bricks
                        if let count = part.sidePairCount { pairs = (pairs ?? 0) + count }
                        if let counts = part.filterStatistics { statistics = (statistics ?? .init()) + counts }
                        if upper == original.upperBound || start.duration(to: clock.now) >= tick { break }
                        lower = upper + 1
                    }
                    let result = RangeResult(largestEdgeRange: first...upper, bricks: bricks,
                                             sidePairCount: pairs, filterStatistics: statistics)
                    return Slice(original: original, result: result, elapsed: start.duration(to: clock.now), chunk: chunk)
                }
            }

            /// Vergibt freie Workerplätze; bei Pause wartet ein einzelner Task auf die Fortsetzung.
            func fill() {
                while active < configuration.workers, !waiting, !continuations.isEmpty || upcoming != nil {
                    guard control.reserve() else {
                        waiting = true
                        group.addTask {
                            try await control.waitForResume()
                            return nil
                        }
                        return
                    }
                    active += 1
                    if !continuations.isEmpty {
                        let next = continuations.removeFirst()
                        submit(next.original, from: next.from, chunk: next.chunk)
                    } else if let range = upcoming {
                        upcoming = ranges.next()
                        submit(range, from: range.lowerBound, chunk: 1)
                    }
                }
            }

            fill()
            while let event = try await group.next() {
                guard let slice = event else {
                    waiting = false
                    fill()
                    continue
                }
                active -= 1
                try Task.checkCancellation()
                let original = slice.original
                let end = slice.result.largestEdgeRange.upperBound
                times[original.lowerBound, default: .zero] += slice.elapsed
                continuation.yield(EulerCore.Batch(edges: slice.result.largestEdgeRange, bricks: slice.result.bricks,
                                                   tripletCount: slice.result.sidePairCount,
                                                   filterStatistics: slice.result.filterStatistics,
                                                   contract: contract, elapsed: slice.elapsed))
                if end < original.upperBound {
                    progress?.update(range: original, fraction: Double(end - original.lowerBound + 1) / Double(original.count))
                    continuations.append((original, end + 1, slice.chunk))
                } else {
                    progress?.update(range: original, fraction: 1)
                    progress?.finished(range: original, elapsed: times.removeValue(forKey: original.lowerBound) ?? .zero)
                }
                fill()
            }
        }
    }
}
