import Testing
@testable import EulerZiegelCore

@Test("Seitenpaartabelle reserviert beide Partnerlisten ohne weitere Such-Hooks")
func sidePairReservation() {
    var table = SidePairTable(range: 240...240)
    let reservation = AddOns.SidePairCapacity(capacity: 32)
    table.add(LegPair(high: 240, low: 117), reservation: reservation)
    table.add(LegPair(high: 240, low: 44), reservation: reservation)

    #expect(table.odd[0].capacity >= 32)
    #expect(table.even[0].capacity >= 32)
    #expect(table.odd[0] == [Side(117)])
    #expect(table.even[0] == [Side(44)])
}

@Test("Side speichert gültige Kanten und ihre Quadrate")
func sideValues() {
    let one = Side(1)
    let maximum = Side(EulerCore.maximumEdge)
    let maxValue = UInt64(EulerCore.maximumEdge)
    #expect(one.value == 1 && one.square == 1)
    #expect(maximum.square == maxValue * maxValue)
    #expect(Side(3) == Side(3))
    #expect(Set([Side(3), Side(3), Side(4)]).count == 2)
    #expect([Side(4), Side(1), Side(3)].sorted().map(\.value) == [1, 3, 4])
}

@Test("Side erlaubt Zwischenwerte und berechnet Flächendiagonalen")
func sideIntermediateValuesAndDiagonals() {
    let intermediate = Side(EulerCore.maximumEdge + 1)
    #expect(intermediate.value == EulerCore.maximumEdge + 1)
    #expect(Side(3).perfectFaceDiagonal(with: Side(4)) == 5)
    #expect(Side(1).perfectFaceDiagonal(with: Side(1)) == nil)
    #expect(Side(EulerCore.maximumEdge).perfectFaceDiagonal(with: Side(EulerCore.maximumEdge)) == nil)
}

@Test("Ziegelprüfung ist unabhängig von der Partnerreihenfolge")
func sidePairPartnerOrder() throws {
    let expected = [Brick(uncheckedA: 240, b: 117, c: 44)]
    let config = try EulerCore.Configuration(from: 1, to: 240)
    for partners in [[44, 117, 50], [117, 50, 44], [50, 44, 117]] {
        let primitives = partners.map { LegPair(high: 240, low: $0) }
        let result = try Euclid.SidePairSearch.searchSidePairs(configuration: config, largestEdges: 240...240, primitives: primitives, hooks: AddOns.RuntimeHooks())
        #expect(result.bricks == expected)
    }
}

private func configured(_ configuration: EulerCore.Configuration, parallel: RangeConfiguration) throws -> EulerCore.Configuration {
    try EulerCore.Configuration(from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                                 algorithm: configuration.algorithm, mode: configuration.mode,
                                 options: configuration.options, workers: parallel.maximumConcurrentTasks,
                                 rangeSize: parallel.rangeSize)
}

@Test func searchCounts() async throws {
    for range in [1...3, 1...240, 45...240, 88...480, 240...240] {
        let expected = referencePairCount(range)
        for method in [EulerCore.Algorithm.euclid, .bruteForce, .gaussian] {
            let config = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchAll(config)
            #expect(serial.tripletCount == expected)
            #expect(serial.bricks == reference(range))
            for workers in [1, 3] {
                let options = try RangeConfiguration(rangeSize: 71, maximumConcurrentTasks: workers)
                let parallel = try await searchAll(try configured(config, parallel: options))
                #expect(parallel.tripletCount == expected)
                #expect(parallel.bricks == serial.bricks)
            }
        }
    }
}

/// Seitenpaare im Bereich, die in einem primitiven Ziegel vorkommen können (keine Kathete ≡ 2 mod 4).
private func referencePairCount(_ range: ClosedRange<Edge>) -> Int {
    let squares = Set((1...(range.upperBound * 2)).map { $0 * $0 })
    var count = 0
    for high in range where high % 4 != 2 {
        for low in range where low < high && low % 4 != 2 && squares.contains(high * high + low * low) {
            count += 1
        }
    }
    return count
}

private func reference(_ range: ClosedRange<Edge>) -> [Brick] {
    var result: [Brick] = []
    let squares = Set((0...(range.upperBound * 2)).map { $0 * $0 })
    for a in range {
        for b in range.lowerBound..<a {
            for c in range.lowerBound..<b {
                if squares.contains(a * a + b * b), squares.contains(a * a + c * c), squares.contains(b * b + c * c) {
                    result.append(Brick(uncheckedA: a, b: b, c: c))
                }
            }
        }
    }
    return result.filter(\.isPrimitive).sorted()
}

@Test func inputValidation() throws {
    #expect(throws: EulerCore.Error.invalidEdgeRange(start: 0, end: 10)) { try EulerCore.Configuration(from: 0, to: 10) }
    #expect(throws: Never.self) { try EulerCore.Configuration(from: 1, to: Int(Int32.max)) }
    #expect(throws: EulerCore.Error.invalidEdgeRange(start: 1, end: EulerCore.maximumEdge + 1)) { try EulerCore.Configuration(from: 1, to: EulerCore.maximumEdge + 1) }
    #expect(throws: EulerCore.Error.invalidParallelConfiguration) { try RangeConfiguration(rangeSize: 0, maximumConcurrentTasks: 1) }
    #expect(throws: EulerCore.Error.invalidParallelConfiguration) { try RangeConfiguration(rangeSize: 1, maximumConcurrentTasks: 0) }
}

@Test("Öffentliche und interne Kantengrenze stimmen überein")
func sharedEdgeLimit() throws {
    let maximum = CoreGlobal.maximumEdge
    #expect(EulerCore.maximumEdge == maximum)
    #expect(try EulerCore.Configuration(from: maximum, to: maximum).edges == maximum...maximum)
    #expect(throws: EulerCore.Error.invalidEdgeRange(start: maximum, end: maximum + 1)) {
        try EulerCore.Configuration(from: maximum, to: maximum + 1)
    }
}

@Test func compareMethodsAndReference() async throws {
    for range in [1...40, 20...80, 40...120, 1...240] {
        let mn = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .euclid)
        let brute = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let expectedCount = referencePairCount(range)
        #expect(try await searchAll(mn).tripletCount == expectedCount)
        #expect(try await searchAll(brute).tripletCount == expectedCount)
        #expect(try await searchAll(mn).bricks == reference(range))
        #expect(try await searchAll(brute).bricks == reference(range))
    }
}

@Test func parallelAndBoundaries() async throws {
    for method in [EulerCore.Algorithm.euclid, .bruteForce, .gaussian] {
        for range in [1...1000, 100...300, 240...240] {
            let config = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchAll(config).bricks
            if range == 1...1000 { #expect(serial.count == 5) }
            for size in [1, 71, 1000] {
                let parallel = try RangeConfiguration(rangeSize: size, maximumConcurrentTasks: 3)
                #expect(try await searchAll(try configured(config, parallel: parallel)).bricks == serial)
                var ranges: [ClosedRange<Edge>] = []
                for try await result in EulerCore.batches(try configured(config, parallel: parallel)) { ranges.append(result.edges) }
                let covered = ranges.flatMap { Array($0) }.sorted()
                #expect(covered == Array(range))
            }
        }
    }
}

@Test func globalLowerBoundAndEarlyExit() async throws {
    let full = try EulerCore.Configuration(from: 1, to: 240)
    let clipped = try EulerCore.Configuration(from: 45, to: 240)
    #expect(try await searchAll(full).bricks.contains(Brick(uncheckedA: 240, b: 117, c: 44)))
    #expect(!(try await searchAll(clipped).bricks).contains(Brick(uncheckedA: 240, b: 117, c: 44)))
    let options = try RangeConfiguration(rangeSize: 50, maximumConcurrentTasks: 2)
    var count = 0
    for try await _ in EulerCore.batches(try configured(full, parallel: options)) {
        count += 1
        break
    }
    #expect(count == 1)
}

private actor WorkerProbe {
    private(set) var active = 0
    private(set) var peak = 0
    private(set) var started = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private let threshold: Int

    init(threshold: Int) { self.threshold = threshold }

    func enter() {
        active += 1
        started += 1
        peak = max(peak, active)
        if started >= threshold {
            let ready = waiters
            waiters = []
            for waiter in ready { waiter.resume() }
        }
    }

    func leave() { active -= 1 }

    func waitUntilStarted() async {
        if started >= threshold { return }
        await withCheckedContinuation { waiters.append($0) }
    }
}

@Test("Batch-Ausführung begrenzt die Workerzahl")
func boundedWorkers() async throws {
    let config = try EulerCore.Configuration(from: 1, to: 3, algorithm: .bruteForce, workers: 3, rangeSize: 1)
    let probe = WorkerProbe(threshold: 3)
    let stream = RangeExecutor.batches(config, makeWorker: {
        { range in
            await probe.enter()
            await probe.waitUntilStarted()
            try Task.checkCancellation()
            await probe.leave()
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    })
    var count = 0
    for try await _ in stream { count += 1 }
    #expect(count == 3)
    #expect(await probe.peak == 3)
    #expect(await probe.active == 0)
}

@Test("Batch meldet die Rechenzeit seines Bereichs im Worker")
func batchElapsed() async throws {
    let config = try EulerCore.Configuration(from: 1, to: 3, algorithm: .bruteForce, workers: 3, rangeSize: 1)
    let clock = ContinuousClock()
    let started = clock.now
    let stream = RangeExecutor.batches(config, makeWorker: {
        { range in
            if range.lowerBound == 2 { try await Task.sleep(for: .milliseconds(20)) }
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    })
    var elapsed: [Edge: Duration] = [:]
    for try await batch in stream { elapsed[batch.edges.lowerBound] = batch.elapsed }
    let total = started.duration(to: clock.now)
    #expect(elapsed.count == 3)
    #expect(try #require(elapsed[2]) >= .milliseconds(20))
    #expect(elapsed.values.allSatisfy { $0 >= .zero && $0 <= total })
}

private actor BatchCancellationProbe {
    private var started = false
    private var stopped = false
    private var startWaiter: CheckedContinuation<Void, Never>?
    private var stopWaiter: CheckedContinuation<Void, Never>?

    func markStarted() { started = true; startWaiter?.resume(); startWaiter = nil }
    func markStopped() { stopped = true; stopWaiter?.resume(); stopWaiter = nil }
    func waitForStart() async {
        if !started { await withCheckedContinuation { startWaiter = $0 } }
    }
    func waitForStop() async {
        if !stopped { await withCheckedContinuation { stopWaiter = $0 } }
    }
}

@Test("Abbruch der Batch-Ausgabe beendet den laufenden Worker")
func batchCancellationStopsWorker() async throws {
    let config = try EulerCore.Configuration(from: 1, to: 10, workers: 1, rangeSize: 1)
    let probe = BatchCancellationProbe()
    let task = Task {
        let stream = RangeExecutor.batches(config, makeWorker: {
            { range in
                await probe.markStarted()
                do {
                    try await Task.sleep(for: .seconds(60))
                    await probe.markStopped()
                    return RangeResult(largestEdgeRange: range, bricks: [])
                } catch {
                    await probe.markStopped()
                    throw error
                }
            }
        })
        for try await _ in stream {}
        try Task.checkCancellation()
    }
    await probe.waitForStart()
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
    await probe.waitForStop()
}

@Test("Stop erreicht den Core auch bei angehaltener Ergebnisübernahme")
func cancellationDuringDelivery() async throws {
    let config = try EulerCore.Configuration(from: 1, to: 1_000_000, algorithm: .bruteForce,
                                             mode: .direct, workers: 1, rangeSize: 100)
    let progress = EulerCore.Progress(configuration: config)
    let gate = BatchCancellationProbe()
    let consumer = Task {
        try await EulerCore.forEachBatch(config, addOns: .init(enabled: true, cancellation: true, progress: progress)) { _ in
            await gate.markStarted()
            await gate.waitForStop()
        }
    }
    await gate.waitForStart()
    consumer.cancel()
    // Erst ein beendeter Lauf liefert dauerhaft dieselbe verstrichene Zeit.
    let deadline = ContinuousClock.now.advanced(by: .seconds(5))
    var before = progress.snapshot()
    repeat {
        try await Task.sleep(for: .milliseconds(10))
        let after = progress.snapshot()
        if before.elapsed == after.elapsed { break }
        before = after
    } while ContinuousClock.now < deadline
    let stopped = progress.snapshot()
    await gate.markStopped()
    await #expect(throws: CancellationError.self) { try await consumer.value }
    #expect(stopped.elapsed == before.elapsed)
    #expect(stopped.activeRanges.isEmpty)
    #expect(stopped.completedRanges < stopped.totalRanges)
}

private enum BatchTestError: Error { case workerFailed }

@Test("Fehler eines Batch-Workers werden weitergegeben")
func batchWorkerError() async throws {
    let config = try EulerCore.Configuration(from: 1, to: 2, workers: 2, rangeSize: 1)
    let stream = RangeExecutor.batches(config, makeWorker: {
        { _ in throw BatchTestError.workerFailed }
    })
    await #expect(throws: BatchTestError.self) {
        for try await _ in stream {}
    }
}

@Test func bruteForceFilterCombinations() async throws {
    let combinations = FilterSet.combinations
    for range in [1...50, 1...240, 40...240, 117...300, 240...240] {
        let referenceConfig = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let expectedCount = referencePairCount(range)
        let expected = try await searchAll(referenceConfig).bricks
        let parallel = try RangeConfiguration(rangeSize: 47, maximumConcurrentTasks: 2)
        for filters in combinations {
            let config = try EulerCore.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce, options: filters.options)
            #expect(try await searchAll(config).tripletCount == expectedCount)
            #expect(try await searchAll(config).bricks == expected)
            #expect(try await searchAll(try configured(config, parallel: parallel)).bricks == expected)
        }
    }
    let config = try EulerCore.Configuration(from: 1, to: 1000, algorithm: .bruteForce, options: FilterSet([.parity, .residues]).options)
    #expect(try await searchAll(config).bricks.count == 5)
}

@Test func upperEdgeArithmeticAndSmallBoundaryRange() async throws {
    let maximum = EulerCore.maximumEdge
    #expect(UInt64(maximum) * UInt64(maximum) <= UInt64.max / 2)
    #expect(UInt64(maximum + 1) * UInt64(maximum + 1) > UInt64.max / 2)

    // Skaliertes (3, 4, 5)-Paar mit größter Kante knapp unter der Grenze.
    let scale = maximum / 4
    let low = 3 * scale
    let high = 4 * scale
    let config = try EulerCore.Configuration(from: low, to: maximum, algorithm: .euclid)
    let result = try Euclid.SidePairSearch.searchSidePairs(configuration: config, largestEdges: high...high,
                              primitives: [LegPair(high: 4, low: 3)], hooks: AddOns.RuntimeHooks())
    #expect(result.sidePairCount == 1)
    #expect(Side(high).perfectFaceDiagonal(with: Side(low)) == 5 * scale)

    // Nur wenige Kandidaten am oberen Ende ausführen, keinen großen Suchlauf.
    let narrow = try EulerCore.Configuration(from: (maximum - 4), to: maximum, algorithm: .bruteForce)
    let expected = try await searchAll(narrow).bricks
    let parallel = try RangeConfiguration(rangeSize: 2, maximumConcurrentTasks: 2)
    #expect(try await searchAll(try configured(narrow, parallel: parallel)).bricks == expected)
}

@Test("Euklid-Parameter mit großen Zwischenwerten bleiben darstellbar")
func directEuclidParameterUpperBound() throws {
    let maximum = EulerCore.maximumEdge
    let m = (maximum + 1) / 2
    let n = m - 1
    let parameters = Euclid.Parameters(m: m, n: n)
    let pair = parameters.legPair()
    let wideM = UInt128(m)
    let wideN = UInt128(n)
    #expect(UInt128(pair.high.value) == 2 * wideM * wideN)
    #expect(UInt128(pair.low.value) == wideM * wideM - wideN * wideN)
    #expect(pair.low.value == maximum)
    #expect(pair.high.value > maximum)
    #expect(UInt128(pair.high.value) <= UInt128(Int.max))

    var generator = Euclid.LegPairGenerator(mStart: m, mEnd: m)
    let first = try generator.next()
    #expect(first != nil)
    #expect(first.map { UInt128($0.high.value) } == wideM * wideM - 1)
    #expect(first.map { UInt128($0.low.value) } == 2 * wideM)
}

@Test func exactPrimitiveGeneratorBound() {
    for edge in Array(1...2000) + [99_999_999, 100_000_000, EulerCore.maximumEdge] {
        let m = Euclid.Parameters.maximumM(maxEdge: edge)
        let limit = 2 * UInt64(edge) * UInt64(edge)
        let square = UInt64(m * m)
        let nextSquare = UInt64((m + 1) * (m + 1))
        #expect(square * square <= limit)
        #expect(nextSquare > limit / nextSquare)
    }
}

@Test func primitivePairsMatchIndependentEnumeration() throws {
    for maximum in [1, 3, 4, 40, 240] {
        let squares = Set((0...(2 * maximum)).map { $0 * $0 })
        var expected: Set<[Edge]> = []
        for high in 1...maximum {
            for low in 1..<high where gcd(high, low) == 1 {
                if squares.contains(high * high + low * low) { expected.insert([high, low]) }
            }
        }
        let actual = try Euclid.SidePairSearch.primitivePairs(maxEdge: maximum, source: Euclid.AllN.self)
        #expect(Set(actual.map { [$0.high.value, $0.low.value] }) == expected)
        #expect(actual.count == expected.count)
    }
}

@Test("Zahlenvertrag begrenzt Quadrate und Euklid-Zwischenwerte")
func coreNumericBounds() throws {
    let edge = CoreGlobal.maximumEdge
    let square = SquareSum(edge) * SquareSum(edge)
    #expect(!square.addingReportingOverflow(square).overflow)
    let m = Euclid.Parameters.maximumM(maxEdge: edge)
    let mSquared = m.multipliedReportingOverflow(by: m)
    #expect(!mSquared.overflow)
    let twiceSquared = mSquared.partialValue.multipliedReportingOverflow(by: 2)
    #expect(!twiceSquared.overflow)
    let configuration = try EulerCore.Configuration(from: edge, to: edge, workers: Int.max, rangeSize: Int.max)
    #expect(configuration.edges == edge...edge)
    #expect(EulerCore.Progress(configuration: configuration).snapshot().totalRanges == 1)
    #expect(throws: EulerCore.Error.invalidEdgeRange(start: 1, end: edge + 1)) {
        try EulerCore.Configuration(from: 1, to: edge + 1)
    }
}

@Suite("Add-ons über Hooks in allen Suchwegen")
struct SearchHookTests {
    /// Sammelt Fortschrittsmeldungen eines synchronen Suchlaufs.
    private final class Fractions { var values: [Double] = [] }

    /// Suchweg-Typ einer Testkonfiguration.
    private static func path(of configuration: EulerCore.Configuration) throws -> any SearchPath.Type {
        try #require(SearchPaths.type(algorithm: configuration.algorithm, mode: configuration.mode))
    }

    /// Alle Kombinationen der Optionswerte eines Suchwegs.
    static func optionCombinations(_ axes: [EulerCore.OptionAxis]) -> [EulerCore.Options] {
        axes.reduce([[:]]) { partial, axis in
            partial.flatMap { options in
                axis.values.map { value in
                    var combined = options
                    combined[axis.key] = value
                    return combined
                }
            }
        }
    }

    /// Alle Suchwege mit allen Optionskombinationen.
    private static let configurations: [EulerCore.Configuration] = EulerCore.Path.all.flatMap { path in
        optionCombinations(path.options).map { options in
            // Die direkte Brute Force wächst kubisch; ein kleinerer Bereich hält die Testlaufzeit gering.
            let upper = path.algorithm == .bruteForce && path.mode == .direct ? 700 : 1_200
            return try! EulerCore.Configuration(from: 44, to: upper, algorithm: path.algorithm, mode: path.mode, options: options)
        }
    }

    @Test("Euklid SidePairs bündelt Fortschritt und meldet den Abschluss")
    func euclidProgressCadence() throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 4, algorithm: .euclid, mode: .sidePairs)
        // Paar außerhalb des Teilbereichs hält den Test unabhängig von der Ziegelsuche.
        let primitives = Array(repeating: LegPair(high: 4, low: 3), count: 131_072)
        let fractions = Fractions()
        let hooks = AddOns.RuntimeHooks(progress: { fractions.values.append($0) })
        _ = try Euclid.SidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...3,
                                                     primitives: primitives, hooks: hooks)
        #expect(fractions.values == (0...256).map { Double($0) / 256 })
    }

    @Test("Meldebudget je Paket einschließlich Grenzfällen",
          arguments: [0, 1, 255, 256, 257, 65_536, 65_537, 131_072, 17_860_000])
    func progressBudget(total: Int) throws {
        let fractions = Fractions()
        let hooks = AddOns.RuntimeHooks(progress: { fractions.values.append($0) })
        for offset in stride(from: 0, to: total, by: total > 32_768 ? 256 : 1) {
            try hooks.step(offset, of: total)
        }
        _ = hooks.finish(count: 0)
        var interval = 1
        while (total - 1) / interval >= 256 { interval *= 2 }
        let expected = stride(from: 0, to: total, by: interval).map { Double($0) / Double(total) }
        #expect(fractions.values == expected + [1])
        #expect(fractions.values.count <= 257)
    }

    @Test("Brute Force meldet innerhalb einer einzelnen Kante und bei kleinen Paketen",
          arguments: [1, 10, 100])
    func partnerProgress(count: Int) throws {
        let range = 10_000...(9_999 + count)
        let config = try EulerCore.Configuration(from: 1, to: range.upperBound, algorithm: .bruteForce)
        for direct in [true, false] {
            let fractions = Fractions()
            let hooks = AddOns.RuntimeHooks(progress: { fractions.values.append($0) })
            if direct {
                _ = try BruteForce.DirectSearch.scan(from: 1, to: range.upperBound, largestEdges: range, hooks: hooks)
            } else {
                _ = try BruteForce.SidePairSearch.searchSidePairs(configuration: config, largestEdges: range, hooks: hooks)
            }
            #expect(fractions.values.count > count + (count <= 16 ? 1 : 0))
            #expect(fractions.values.count <= 257)
            #expect(fractions.values == fractions.values.sorted())
            #expect(fractions.values.last == 1)
        }
    }

    @Test("Abbruch am ersten Kontrollpunkt zwischen zwei Meldungen")
    func cancellationBetweenReports() async throws {
        let task = Task {
            let hooks = AddOns.RuntimeHooks(progress: { fraction in
                if fraction == 0 { withUnsafeCurrentTask { $0?.cancel() } }
            })
            try hooks.step(0, of: 131_072)
            try hooks.step(256, of: 131_072)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test("Alle Hook-Varianten liefern dieselben Ziegel", arguments: configurations)
    func variantsMatch(configuration: EulerCore.Configuration) throws {
        try checkVariants(Self.path(of: configuration), configuration)
    }

    private func checkVariants<P: SearchPath>(_ path: P.Type, _ configuration: EulerCore.Configuration) throws {
        let range = 300...1_200
        let prepared = try P.prepareRun(configuration)
        func search<H: SearchHooks>(hooks: H) throws -> RangeResult {
            try P.scanRange(range, configuration: configuration, prepared: prepared, hooks: hooks)
        }
        let base = try search(hooks: NoHooks())
        #expect(base.sidePairCount == nil)
        #expect(!base.bricks.isEmpty)
        let counted = try search(hooks: AddOns.RuntimeHooks())
        #expect(counted.bricks.sorted() == base.bricks.sorted())
        let countsTriplets = configuration.path.addOns.contains(.tripletCount)
        #expect((counted.sidePairCount != nil) == countsTriplets)
        for cancellation in [false, true] {
            for tripletCount in [false, true] {
                for capacity in [0, 4] {
                    let fractions = Fractions()
                    let hooks = AddOns.RuntimeHooks(cancellation: cancellation, progress: { fractions.values.append($0) },
                                             tripletCount: tripletCount, sidePairCapacity: capacity)
                    let result = try search(hooks: hooks)
                    #expect(result.bricks.sorted() == base.bricks.sorted())
                    #expect(result.sidePairCount == (tripletCount ? counted.sidePairCount : nil))
                    #expect(fractions.values.last == 1)
                    #expect(fractions.values == fractions.values.sorted())
                }
            }
        }
    }

    @Test("Abbruch-Add-on beendet einen laufenden Bereich, ohne Add-on läuft er durch", arguments: configurations)
    func cancellationHook(configuration: EulerCore.Configuration) async throws {
        try await checkCancellation(Self.path(of: configuration), configuration)
    }

    /// Bereitet außerhalb abgebrochener Tasks vor; nur die Bereichssuche läuft abgebrochen.
    private func checkCancellation<P: SearchPath>(_ path: P.Type, _ configuration: EulerCore.Configuration) async throws {
        let prepared = try P.prepareRun(configuration)
        let checked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try P.scanRange(300...1_200, configuration: configuration, prepared: prepared, hooks: AddOns.RuntimeHooks(cancellation: true)).bricks.count
        }
        await #expect(throws: CancellationError.self) { try await checked.value }
        let unchecked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try P.scanRange(300...1_200, configuration: configuration, prepared: prepared, hooks: AddOns.RuntimeHooks(cancellation: false)).bricks.count
        }
        #expect(try await unchecked.value > 0)
    }
}

@Suite("Filterstatistik der Brute Force")
struct FilterStatisticsTests {
    private static let filters = FilterSet.combinations

    @Test("SidePairs: Zählwerte sind konsistent und ändern keine Ergebnisse", arguments: filters)
    func sidePairs(filters: FilterSet) throws {
        let configuration = try EulerCore.Configuration(from: 44, to: 1_200, algorithm: .bruteForce, options: filters.options)
        let plain = AddOns.RuntimeHooks()
        let base = try BruteForce.SidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 300...1_200, hooks: plain)
        let counting = AddOns.FilterCountingHooks(AddOns.RuntimeHooks())
        let result = try BruteForce.SidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 300...1_200, hooks: counting)
        let statistics = counting.filterStatistics
        #expect(result.bricks.sorted() == base.bricks.sorted())
        #expect(statistics.candidates == statistics.lowerBoundRejected + statistics.parityRejected + statistics.residueRejected + statistics.squareChecks)
        #expect(statistics.hits - statistics.primitiveSkippedPairs == result.sidePairCount)
        #expect((statistics.parityRejected > 0) == filters.contains(.parity))
        #expect((statistics.residueRejected > 0) == filters.contains(.residues))
    }

    @Test("Direkt: Zählwerte sind konsistent und ändern keine Ergebnisse", arguments: filters)
    func direct(filters: FilterSet) throws {
        let base = try BruteForce.DirectSearch.scan(from: 44, to: 700, filters: filters)
        let counting = AddOns.FilterCountingHooks(AddOns.RuntimeHooks())
        let bricks = try BruteForce.DirectSearch.scan(from: 44, to: 700, options: filters.options, largestEdges: 44...700, hooks: counting)
        let statistics = counting.filterStatistics
        #expect(bricks.sorted() == base.sorted())
        // Per Schrittweite übersprungene Paare zählen als Kandidat und Paritätsablehnung.
        #expect(statistics.candidates == statistics.lowerBoundRejected + statistics.parityRejected + statistics.residueRejected + statistics.squareChecks)
        #expect(statistics.hits >= 3 * bricks.count)
        #expect((statistics.parityRejected > 0) == filters.contains(.parity))
        #expect((statistics.residueRejected > 0) == filters.contains(.residues))
    }

    @Test("Unterkante zählt nur zusätzliche Ausschlüsse vor der Parität", arguments: filters)
    func lowerBoundCounts(filters: FilterSet) throws {
        // a = 12: b ab 5, gültige Partner 5 und 9. Je vier Positionen
        // entfallen für b und für jede der beiden c-Schleifen.
        let config = try EulerCore.Configuration(from: 1, to: 12, algorithm: .bruteForce, options: filters.options)
        let pairs = AddOns.FilterCountingHooks(AddOns.RuntimeHooks())
        _ = try BruteForce.SidePairSearch.searchSidePairs(configuration: config, largestEdges: 12...12, hooks: pairs)
        #expect(pairs.filterStatistics.candidates == 11)
        #expect(pairs.filterStatistics.lowerBoundRejected == (filters.contains(.lowerBound) ? 4 : 0))
        let direct = AddOns.FilterCountingHooks(AddOns.RuntimeHooks())
        _ = try BruteForce.DirectSearch.scan(from: 1, to: 12, options: filters.options, largestEdges: 12...12, hooks: direct)
        #expect(direct.filterStatistics.lowerBoundRejected == (filters.contains(.lowerBound) ? 12 : 0))
    }

    @Test("Unterkante erhält Grenzpaare und skalierte Ziegel")
    func partnerBoundary() throws {
        #expect(firstPartner(of: 1, minimum: 1) == 1)
        #expect(firstPartner(of: 4, minimum: 1) == 3)
        #expect(firstPartner(of: 8, minimum: 1) == 5)
        #expect(firstPartner(of: 240, minimum: 44) == 44)
        let bricks = try BruteForce.DirectSearch.scan(
            from: 88, to: 480, largestEdges: 480...480, hooks: AddOns.RuntimeHooks()
        )
        #expect(bricks.contains(Brick(uncheckedA: 480, b: 234, c: 88)))
    }

    @Test("Direkt: Parität per Schrittweite ergibt fast dieselbe Kandidatenzahl wie ohne Filter")
    func directParityCandidates() throws {
        func statistics(_ options: EulerCore.Options) throws -> EulerCore.FilterStatistics {
            let counting = AddOns.FilterCountingHooks(AddOns.RuntimeHooks())
            _ = try BruteForce.DirectSearch.scan(from: 1, to: 2_000, options: options, largestEdges: 1...2_000, hooks: counting)
            return counting.filterStatistics
        }
        // Zahlen wie mit der CLI: `--ranges 1-2000 --option residues=on [--option parity=on]`.
        let plain = try statistics(["residues": "on"])
        let parity = try statistics(["parity": "on", "residues": "on"])
        #expect(parity.parityRejected == 816_511)
        #expect(parity.candidates == 3_346_862 && plain.candidates == 3_347_642)
        #expect(parity.lowerBoundRejected == 185_013 && plain.lowerBoundRejected == 185_013)
        #expect(parity.hits < plain.hits)
    }

    @Test("Batches liefern die Statistik nur bei eingeschaltetem Add-on")
    func batches() async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 600, algorithm: .bruteForce, options: ["parity": "on"], workers: 2, rangeSize: 150)
        var total = EulerCore.FilterStatistics()
        var tripletCount = 0
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true, filterStatistics: true)) {
            total = total + (try #require(batch.filterStatistics))
            tripletCount += batch.tripletCount ?? 0
        }
        #expect(total.hits - total.primitiveSkippedPairs == tripletCount)
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true)) {
            #expect(batch.filterStatistics == nil)
        }
    }
}

@Test("Signposts ändern keine Ergebnisse", arguments: [EulerCore.Algorithm.euclid, .bruteForce, .gaussian])
func signpostsKeepResults(algorithm: EulerCore.Algorithm) async throws {
    let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: algorithm, workers: 2, rangeSize: 250)
    func collect(_ addOns: EulerCore.AddOns) async throws -> ([Brick], Int) {
        var bricks: [Brick] = []
        var count = 0
        for try await batch in EulerCore.batches(configuration, addOns: addOns) {
            bricks += batch.bricks
            count += batch.tripletCount ?? 0
        }
        return (bricks.sorted(), count)
    }
    let plain = try await collect(.init(enabled: true, tripletCount: true))
    let marked = try await collect(.init(enabled: true, tripletCount: true, signposts: true))
    #expect(plain.0 == marked.0 && plain.1 == marked.1)
    #expect(plain.0.count == 5)
}

@Suite("Brute-Force-Filter als Typen")
struct BruteForceFilterTypeTests {
    /// Zählt Abweichungen eines Filtertyps von der Laufzeitreferenz `FilterSet`.
    private struct Mismatches: BruteForce.FilterWork {
        let filters: FilterSet

        func run<F: BruteForce.Filter>(_ filter: F.Type) -> Int {
            var count = F.Parity.skipsOddPairs == filters.contains(.parity) ? 0 : 1
            for a in 1...40 {
                let start = filters.contains(.lowerBound) ? firstPartner(of: a, minimum: 1) : 1
                if F.Bound.start(of: a, minimum: 1) != start { count += 1 }
                for b in 1...40 where F.Parity.allows(a, b) != filters.allowsParity(a, b) { count += 1 }
            }
            for value in SquareSum(0)...SquareSum(512) where F.Residue.allows(value) != filters.allowsSquareCandidate(value) {
                count += 1
            }
            return count
        }
    }

    @Test("Alle acht Kombinationen entsprechen der Laufzeitreferenz",
          arguments: FilterSet.combinations)
    func typesMatchRuntime(filters: FilterSet) throws {
        #expect(try BruteForce.Options.withFilter(filters.options, Mismatches(filters: filters)) == 0)
    }
}

@Suite("Euklid-Erzeugung als Typen")
struct EuclidGeneratorTests {
    @Test("Alle drei Quellen liefern dieselben primitiven Paare", arguments: [1, 4, 5, 100, 1_000, 30_000])
    func sourcesAgree(maxEdge: Edge) throws {
        let reference = try Euclid.SidePairSearch.primitivePairs(maxEdge: maxEdge, source: Euclid.AllN.self)
        let step = try Euclid.SidePairSearch.primitivePairs(maxEdge: maxEdge, source: Euclid.OddStep.self)
        let tree = try Euclid.SidePairSearch.primitivePairs(maxEdge: maxEdge, source: Euclid.BerggrenTree.self)
        #expect(Set(step) == Set(reference) && step.count == reference.count)
        #expect(Set(tree) == Set(reference) && tree.count == reference.count)
        #expect(reference.allSatisfy { gcd($0.high.value, $0.low.value) == 1 })
    }

    @Test("Skalierte Paare der Direktsuche sind je Quelle gleich", arguments: [(1, 240), (44, 1_000), (300, 5_000)])
    func scaledPairsAgree(bounds: (Edge, Edge)) throws {
        let reference = try Euclid.DirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: Euclid.AllN.self)
        #expect(try Euclid.DirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: Euclid.OddStep.self) == reference)
        #expect(try Euclid.DirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: Euclid.BerggrenTree.self) == reference)
    }
}
