import Testing
import Synchronization
@testable import EulerZiegelCore

@Suite("Liefertakt mit Teilstücken", .timeLimit(.minutes(1)))
struct DeliveryTickTests {
    @Test("Teilstücke liefern dieselben Ziegel lückenlos auf allen Suchwegen", arguments: EulerCore.Path.all)
    func sameBricks(path: EulerCore.Path) async throws {
        // 1 ms Takt erzwingt viele Teilstücke, auch bei schnellen Suchwegen.
        let config = try EulerCore.Configuration(from: 1, to: 1_500, algorithm: path.algorithm, mode: path.mode,
                                                 workers: 2, rangeSize: 500, tick: .milliseconds(1))
        let control = EulerCore.RunControl()
        let progress = EulerCore.Progress(configuration: config)
        var edges: [ClosedRange<Edge>] = []
        var bricks: [Brick] = []
        try await EulerCore.forEachBatch(config, addOns: .init(enabled: true, progress: progress), control: control) { batch in
            edges.append(batch.edges)
            bricks += batch.bricks
        }
        let sorted = edges.sorted { $0.lowerBound < $1.lowerBound }
        #expect(sorted.first?.lowerBound == 1 && sorted.last?.upperBound == 1_500)
        #expect(zip(sorted, sorted.dropFirst()).allSatisfy { $0.upperBound + 1 == $1.lowerBound })
        // Teilstücke bleiben innerhalb ihres Pakets.
        #expect(sorted.allSatisfy { ($0.lowerBound - 1) / 500 == ($0.upperBound - 1) / 500 })
        #expect(try await searchAll(config).bricks == bricks.sorted())
        #expect(control.state == .ended)
        // Die Hook-Meldungen der Teilstücke zählen zu ihren Paketen, nicht als eigene.
        let snapshot = progress.snapshot()
        #expect(snapshot.completedRanges == 3 && snapshot.searchFraction == 1)
        #expect(snapshot.activeFractions.keys.allSatisfy { [1, 501, 1_001].contains($0) })
    }

    @Test("Ein Teilbereich meldet seinen Anteil am Paket")
    func partialProgress() throws {
        let config = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 500)
        let progress = EulerCore.Progress(configuration: config)
        progress.update(range: 101...200, fraction: 0.5)
        #expect(progress.snapshot().activeFractions == [1: 0.3])
        // Ein früherer Teilbereich senkt den Paketanteil nicht.
        progress.update(range: 1...100, fraction: 1)
        #expect(progress.snapshot().activeFractions == [1: 0.3])
        // Über eine Paketgrenze hinweg gilt der Bereich selbst als Paket.
        progress.update(range: 401...600, fraction: 0.5)
        #expect(progress.snapshot().activeFractions == [1: 0.3, 401: 0.5])
    }

    @Test("Der Fortschritts-Hook eines Suchwegs meldet Teilbereiche unter dem Paket")
    func hookInsidePackage() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 1_000)
        let progress = EulerCore.Progress(configuration: config)
        let worker = try SearchDispatcher.prepare(config, addOns: .init(enabled: true, progress: progress))
        _ = try await worker(101...200)
        #expect(progress.snapshot().activeFractions == [1: 0.2])
    }

    @Test("Eine Pause greift innerhalb eines Pakets nach dem laufenden Teilstück")
    func pauseInsidePackage() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 1_000, workers: 1, rangeSize: 1_000, tick: .milliseconds(20))
        let control = EulerCore.RunControl()
        let progress = EulerCore.Progress(configuration: config)
        let calls = Atomic<Int>(0)
        let run = RangeExecutor.start(config, makeWorker: {
            { range in
                calls.wrappingAdd(1, ordering: .relaxed)
                // Rechenzeit wächst mit der Kantenzahl, damit die Aufrufe nicht über das Paket hinauswachsen.
                try await Task.sleep(for: .microseconds(100 * range.count))
                return RangeResult(largestEdgeRange: range, bricks: [])
            }
        }, progress: progress, control: control)
        defer { run.task.cancel() }
        var edges: [ClosedRange<Edge>] = []
        var pausedOnce = false
        for try await batch in run.stream {
            edges.append(batch.edges)
            if edges.count == 1 {
                #expect(batch.edges.upperBound < 1_000)
                control.pause()
            }
            control.delivered()
            // Höchstens das schon vergebene Teilstück läuft aus, dann bestätigt die Steuerung die Pause.
            if !pausedOnce, control.state != .running {
                if edges.count == 1 { continue }
                try await waitForPause(control)
                pausedOnce = true
                #expect(edges.count == 2)
                #expect(batch.edges.upperBound < 1_000)
                let frozen = calls.load(ordering: .relaxed)
                // Das Paket bleibt aktiv, seine Dauer steht während der Pause.
                let duration = try #require(progress.snapshot().activeDurations[1])
                try await Task.sleep(for: .milliseconds(60))
                #expect(calls.load(ordering: .relaxed) == frozen)
                #expect(progress.snapshot().activeDurations[1] == duration)
                control.resume()
            }
        }
        #expect(pausedOnce)
        #expect(edges.count > 1)
        #expect(edges.flatMap { Array($0) } == Array(1...1_000))
    }

    @Test("Aufrufe wachsen, solange sie kürzer als ein Viertel Takt sind")
    func growingCalls() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 10_000, workers: 1, rangeSize: 10_000, tick: .seconds(60))
        let sizes = Mutex<[Int]>([])
        let run = RangeExecutor.start(config, makeWorker: {
            { range in
                sizes.withLock { $0.append(range.count) }
                return RangeResult(largestEdgeRange: range, bricks: [])
            }
        }, control: EulerCore.RunControl())
        var edges: [ClosedRange<Edge>] = []
        for try await batch in run.stream { edges.append(batch.edges) }
        // Ein Teilstück deckt das schnelle Paket ab; die Aufrufe verdoppeln sich bis zum Paketende.
        #expect(edges == [1...10_000])
        let observed = sizes.withLock { $0 }
        #expect(observed.prefix(4) == [1, 2, 4, 8])
        #expect(observed.reduce(0, +) == 10_000)
    }

    @Test("Ohne Steuerung liefert jedes Paket genau einen Batch")
    func fixedWithoutControl() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 1_500, workers: 2, rangeSize: 500, tick: .milliseconds(1))
        var edges: [ClosedRange<Edge>] = []
        for try await batch in EulerCore.batches(config) { edges.append(batch.edges) }
        #expect(edges.sorted { $0.lowerBound < $1.lowerBound } == [1...500, 501...1_000, 1_001...1_500])
    }
}
