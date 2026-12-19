import Foundation
import Synchronization

/// Externer Takt für den gesamten Lauf. Eine Lieferung löscht kein fremdes Signal.
private final class Pulse: Sendable {
    private let generation = Atomic<Int>(0)
    var current: Int { generation.load(ordering: .relaxed) }

    func advance() {
        generation.wrappingAdd(1, ordering: .relaxed)
    }
}

/// Nur für den Versuch. Die Produktionsablage wird nicht geöffnet.
private struct Delivery: Sendable {
    let time: Duration
    let range: ClosedRange<Edge>
    let original: ClosedRange<Edge>
    let result: Totals
}

private struct Totals: Sendable, Equatable {
    var bricks: [Brick] = []
    var pairs: Int?
    var filters: EulerCore.FilterStatistics?

    mutating func add(_ found: [Brick], _ count: Int?, _ statistics: EulerCore.FilterStatistics?) {
        bricks.append(contentsOf: found)
        if let count { pairs = (pairs ?? 0) + count }
        if let statistics { filters = (filters ?? .init()) + statistics }
    }
}

private struct Run {
    let deliveries: [Delivery]
    let duration: Duration

    func validate(_ config: EulerCore.Configuration) throws -> Totals {
        let coverage = try EulerCore.Coverage(deliveries.map(\.range))
        let missing = try config.remaining(after: coverage)
        precondition(missing == nil)
        var total = Totals()
        for d in deliveries {
            precondition(d.original.contains(d.range.lowerBound) && d.original.contains(d.range.upperBound))
            precondition(d.result.bricks.allSatisfy { d.range.contains($0.a) })
            total.add(d.result.bricks, d.result.pairs, d.result.filters)
        }
        total.bricks.sort()
        return total
    }

    /// Größter Abstand zwischen zwei Lieferungen desselben Ausgangspakets, inklusive Start.
    func summary() -> String {
        var last: [Int: Duration] = [:]
        var gap = Duration.zero
        for d in deliveries {
            let key = d.original.lowerBound
            gap = max(gap, d.time - (last[key] ?? .zero))
            last[key] = d.time
        }
        return "Dauer \(duration) | Lieferungen \(deliveries.count) | erste \(deliveries.first?.time ?? .zero) | längste Pause \(gap)"
    }
}

@main
private enum Workerzeit {
    /// Genau ein zusammenhängender Auftrag je Task. Nur abgeschlossene a-Kanten werden sichtbar.
    static func run(_ config: EulerCore.Configuration, statistics: Bool, interval: Int?,
                    stopAfterFirst: Bool = false, live: Bool = false) async throws -> Run {
        precondition(config.algorithm == .bruteForce && config.workRangeCount <= config.workers)
        let worker = try SearchDispatcher.prepare(config, addOns: .init(
            enabled: true, cancellation: true, tripletCount: true, filterStatistics: statistics))
        let pulse = Pulse()
        let journal = Mutex<[Delivery]>([])
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))
        let start = ContinuousClock.now
        if let interval {
            timer.schedule(deadline: .now() + .milliseconds(interval), repeating: .milliseconds(interval))
            timer.setEventHandler { pulse.advance() }
        }
        timer.resume()
        defer { timer.cancel() }
        try await withThrowingTaskGroup(of: Void.self) { group in
            for range in config.workRanges {
                group.addTask {
                    var generation = pulse.current
                    var lower = range.lowerBound
                    var total = Totals()
                    while lower <= range.upperBound {
                        var end = lower
                        while true {
                            try Task.checkCancellation()
                            if interval == nil { end = range.upperBound }
                            let part = try await worker(interval == nil ? range : end...end)
                            total.add(part.bricks, part.sidePairCount, part.filterStatistics)
                            // Der Wiederaufnahmetest erzeugt das Signal unabhängig vom Rechnertempo.
                            if stopAfterFirst { pulse.advance() }
                            let observed = pulse.current
                            if observed != generation || end == range.upperBound {
                                generation = observed
                                break
                            }
                            end += 1
                        }
                        journal.withLock {
                            $0.append(Delivery(time: start.duration(to: .now), range: lower...end,
                                               original: range, result: total))
                        }
                        if live {
                            print("\(start.duration(to: .now)) | \(lower)...\(end) | Ziegel \(total.bricks.count)")
                        }
                        if stopAfterFirst { return }
                        total = Totals()
                        lower = end + 1
                    }
                }
            }
            try await group.waitForAll()
        }
        let elapsed = start.duration(to: .now)
        return Run(deliveries: journal.withLock { $0 }, duration: elapsed)
    }

    static func main() async throws {
        for mode in [EulerCore.Mode.direct, .sidePairs] {
            let test = try EulerCore.Configuration(from: 1, to: 8_000, algorithm: .bruteForce, mode: mode,
                workers: 4, rangeSize: 4_000, selection: [1...1, 3...3_500, 4_500...8_000])
            let reference = try await run(test, statistics: true, interval: nil).validate(test)
            let partial = try await run(test, statistics: true, interval: 1, stopAfterFirst: true)
            let coverage = try EulerCore.Coverage(partial.deliveries.map(\.range))
            guard let rest = try test.remaining(after: coverage) else { fatalError("Keine Unterbrechung") }
            let resumed = try await run(rest, statistics: true, interval: 1)
            let combined = try Run(deliveries: partial.deliveries + resumed.deliveries,
                                   duration: .zero).validate(test)
            precondition(reference == combined && !reference.bricks.isEmpty)
            print(mode, "Teilstand und Wiederaufnahme stimmen", reference.bricks.count)
            if CommandLine.arguments.contains("--check") { continue }
            let live = CommandLine.arguments.contains("--live")
            let small = CommandLine.arguments.contains("--small")
            let width = small ? 10_000 : 1_200
            let starts = small ? [1, 10_001, 20_001, 30_001] : [1_000_001, 2_000_001, 4_000_001, 6_000_001]
            let ranges = starts.map { $0...($0 + width - 1) }
            let config = try EulerCore.Configuration(from: 1, to: small ? 40_000 : 6_001_200, algorithm: .bruteForce, mode: mode,
                workers: 4, rangeSize: width, selection: ranges)
            var expected: Totals?
            let tick = small ? 100 : 1_000
            let intervals: [Int?] = live ? [nil, tick] : [nil, tick, tick, nil]
            for interval in intervals {
                let result = try await run(config, statistics: false, interval: interval, live: live)
                let total = try result.validate(config)
                if let expected { precondition(expected == total) }
                expected = total
                print(mode, interval == nil ? "fest" : "\(tick) ms", result.summary())
            }
        }
    }
}
