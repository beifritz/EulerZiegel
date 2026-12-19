import Foundation
import EulerZiegelCore

/// Spielt identische Lieferungen mit verschiedenen virtuellen Speicherintervallen ab.
enum Puffer {
    typealias Event = (time: Duration, batch: EulerCore.Batch)

    static func test(_ folder: URL) async throws {
        for mode in [EulerCore.Mode.direct, .sidePairs] {
            let config = try EulerCore.Configuration(from: 1, to: 100_037, algorithm: .bruteForce,
                mode: mode, workers: 4, rangeSize: 5_000, selection: [1...49_970, 50_101...100_037])
            var events: [Event] = []
            let start = ContinuousClock.now
            try await EulerCore.forEachBatch(config, addOns: .init(enabled: true, tripletCount: true)) {
                events.append((start.duration(to: .now), $0))
            }
            precondition(events.count > 20)
            for ms in [0, 100, 500, 1_000, 1_000, 500, 100, 0] {
                try await replay(events, config, folder, ms)
            }
        }
    }

    /// Die Zuordnung zu Zeitfenstern folgt der ursprünglichen Ankunftszeit.
    /// Bei einer Lücke oder einem Fensterwechsel beginnt ein neuer Bestandsbereich.
    static func replay(_ events: [Event], _ config: EulerCore.Configuration, _ folder: URL, _ ms: Int) async throws {
        let url = folder.appendingPathComponent(UUID().uuidString + ".sqlite")
        let db = try SQLiteStore(url: url)
        let run = SearchRun(profileName: "Puffer", contract: config.contract,
                            execution: .init(configuration: config, addOns: .init(enabled: true, tripletCount: true)))
        try db.begin(run)
        var pending: [EulerCore.Batch] = []
        var count = 0
        var recorded = Duration.zero
        var maxUnsaved = 0
        var outstanding = 0
        func flush() throws {
            var current: EulerCore.Batch?
            func write(_ value: EulerCore.Batch) throws {
                try db.record(value, run: run.id)
                count += 1
                recorded += value.elapsed
            }
            for batch in pending.sorted(by: { $0.edges.lowerBound < $1.edges.lowerBound }) {
                if let previous = current {
                    if previous.edges.upperBound + 1 == batch.edges.lowerBound {
                        current = previous.joined(with: batch)
                        continue
                    }
                    try write(previous)
                }
                current = batch
            }
            if let current { try write(current) }
            pending.removeAll(keepingCapacity: true)
            outstanding = 0
        }
        let start = ContinuousClock.now
        var window = 0
        for event in events {
            if ms > 0 {
                let index = Int(event.time / Duration.milliseconds(ms))
                if index != window { try flush() }
                window = index
            }
            pending.append(event.batch)
            outstanding += event.batch.edges.count
            maxUnsaved = max(maxUnsaved, outstanding)
            if ms == 0 { try flush() }
        }
        try flush()
        let writeTime = start.duration(to: .now)
        try db.finish(run: run.id, seconds: writeTime.inSeconds, status: .finished)
        let load = ContinuousClock.now
        let stored = try StoredSearch(url: url, configuration: config)
        let loadTime = load.duration(to: .now)
        let bricks = try stored.store.bricks(series: config.contract.series)
        precondition(stored.remaining == nil && stored.coverage.ranges.count == count)
        precondition(stored.coverage.ranges.reduce(0) { $0 + $1.count } == 99_907)
        precondition(bricks.sorted() == events.flatMap { $0.batch.bricks }.sorted())
        precondition(recorded == events.reduce(Duration.zero) { $0 + $1.batch.elapsed })
        let checker = try EulerCore.Configuration(from: 1, to: 100_037, algorithm: .gaussian, workers: 4, rangeSize: 5_000)
        let checkStart = ContinuousClock.now
        let check = try StoredCheck(store: stored.store, reference: config.contract.series, checker: checker)
        var verified = 0
        try await check.run(profileName: "Gauß", addOns: .init()) { result in
            precondition(result.isMatch)
            verified += 1
        }
        let checkTime = checkStart.duration(to: .now)
        precondition(verified == count)
        print(config.mode.rawValue, ms, count, maxUnsaved,
              [writeTime, loadTime, checkTime].map { ($0.inSeconds * 1000).formatted(.number.precision(.fractionLength(2))) })
    }
}
