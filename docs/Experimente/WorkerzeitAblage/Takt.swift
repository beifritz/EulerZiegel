import Foundation
import Synchronization

private final class Signal: Sendable {
    let generation = Atomic<Int>(0)
}

private struct Slice: Sendable {
    let original: ClosedRange<Edge>
    let batch: EulerCore.Batch
    let ready: ContinuousClock.Instant
}

/// Messpunkte an der Übergabe, nie innerhalb einer mathematischen Schleife.
public enum Measurement {
    public static let waits = Mutex<[Duration]>([])
    public static let deliveries = Mutex<[ContinuousClock.Instant]>([])
    /// Vom Schreibpuffer angenommene Kanten und höchste Zahl gleichzeitig ausstehender Teile.
    public static let received = Mutex<Int>(0)
    public static let maxPending = Mutex<Int>(0)
}

extension EulerCore {
    /// Nur der Versuch ersetzt forEachBatch. Je Worker ist höchstens eine Lieferung ausstehend.
    /// Jedes Teilstück wird über `control` einzeln vergeben und nach der Lieferung bestätigt.
    /// Eine Pause greift damit spätestens nach dem nächsten Takt, nicht erst am Paketende.
    public static func forEachBatch(_ configuration: Configuration, addOns: AddOns, control: RunControl? = nil,
                                    deliver: (Batch) async throws -> Void) async throws {
        guard configuration.algorithm == .bruteForce,
              let value = ProcessInfo.processInfo.environment["TICK_MS"],
              let ms = Int(value), ms > 0 else {
            return try await fixedBatches(configuration, addOns: addOns, control: control, deliver: deliver)
        }
        try control?.begin()
        defer { control?.end() }
        try addOns.validate()
        try Task.checkCancellation()
        let progress = addOns.enabled ? addOns.progress : nil
        progress?.started(control: control)
        defer { progress?.ended() }
        let worker = try SearchDispatcher.prepare(configuration, addOns: .init(enabled: addOns.enabled,
            cancellation: addOns.cancellation, tripletCount: addOns.tripletCount,
            sidePairCapacity: addOns.sidePairCapacity, filterStatistics: addOns.filterStatistics))
        let signal = Signal()
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))
        timer.schedule(deadline: .now() + .milliseconds(ms), repeating: .milliseconds(ms))
        timer.setEventHandler { signal.generation.wrappingAdd(1, ordering: .relaxed) }
        timer.resume()
        defer { timer.cancel() }
        progress?.prepared()
        let contract = configuration.contract
        try await withThrowingTaskGroup(of: Slice?.self) { group in
            var ranges = configuration.workRanges.makeIterator()
            var upcoming = ranges.next()
            // Fortsetzungen begonnener Originalpakete haben Vorrang vor neuen Paketen.
            var continuations: [(original: ClosedRange<Edge>, from: Edge)] = []
            var active = 0
            var waiting = false
            func submit(_ original: ClosedRange<Edge>, from first: Edge) {
                group.addTask {
                    let generation = signal.generation.load(ordering: .relaxed)
                    let start = ContinuousClock.now
                    if first == original.lowerBound { progress?.update(range: original, fraction: 0) }
                    var bricks: [Brick] = []
                    var pairs: Int?
                    var stats: FilterStatistics?
                    var a = first
                    while true {
                        try Task.checkCancellation()
                        let part = try await worker(a...a)
                        bricks += part.bricks
                        if let n = part.sidePairCount { pairs = (pairs ?? 0) + n }
                        if let s = part.filterStatistics { stats = (stats ?? .init()) + s }
                        if a == original.upperBound || signal.generation.load(ordering: .relaxed) != generation { break }
                        a += 1
                    }
                    let ready = ContinuousClock.now
                    let batch = Batch(edges: first...a, bricks: bricks, tripletCount: pairs,
                                      filterStatistics: stats, contract: contract, elapsed: start.duration(to: ready))
                    return Slice(original: original, batch: batch, ready: ready)
                }
            }
            /// Vergibt freie Workerplätze. Bei Pause wartet ein einzelner Task auf die Fortsetzung.
            func fill() {
                while active < configuration.workers, !waiting, !continuations.isEmpty || upcoming != nil {
                    if let control, !control.reserve() {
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
                        submit(next.original, from: next.from)
                    } else if let range = upcoming {
                        upcoming = ranges.next()
                        submit(range, from: range.lowerBound)
                    }
                }
            }
            fill()
            var times: [Int: Duration] = [:]
            while let event = try await group.next() {
                guard let slice = event else {
                    waiting = false
                    fill()
                    continue
                }
                active -= 1
                try Task.checkCancellation()
                let range = slice.original
                let end = slice.batch.edges.upperBound
                let now = ContinuousClock.now
                Measurement.waits.withLock { $0.append(slice.ready.duration(to: now)) }
                try await deliver(slice.batch)
                control?.delivered()
                Measurement.deliveries.withLock { $0.append(.now) }
                times[range.lowerBound, default: .zero] += slice.batch.elapsed
                progress?.update(range: range, fraction: Double(end - range.lowerBound + 1) / Double(range.count))
                if end < range.upperBound {
                    continuations.append((range, end + 1))
                } else {
                    progress?.finished(range: range, elapsed: times.removeValue(forKey: range.lowerBound) ?? .zero)
                }
                fill()
            }
            try Task.checkCancellation()
        }
    }
}

extension EulerCore.Batch {
    /// Nur innerhalb eines noch ungesicherten Puffers desselben Versuchslaufs verwenden.
    public func joined(with next: Self) -> Self {
        precondition(contract == next.contract && edges.upperBound + 1 == next.edges.lowerBound)
        precondition((tripletCount == nil) == (next.tripletCount == nil))
        precondition((filterStatistics == nil) == (next.filterStatistics == nil))
        return Self(edges: edges.lowerBound...next.edges.upperBound, bricks: bricks + next.bricks,
                    tripletCount: tripletCount.map { $0 + (next.tripletCount ?? 0) },
                    filterStatistics: filterStatistics.map { $0 + (next.filterStatistics ?? .init()) },
                    contract: contract, elapsed: elapsed + next.elapsed)
    }
}
