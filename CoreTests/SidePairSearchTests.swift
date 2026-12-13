import Testing
@testable import EulerZiegelCore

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
    let config = try BrickSearchConfiguration(from: 1, to: 240)
    for partners in [[44, 117, 50], [117, 50, 44], [50, 44, 117]] {
        let primitives = partners.map { LegPair(high: 240, low: $0) }
        let result = try EuclidSidePairSearch.searchSidePairs(configuration: config, largestEdges: 240...240, primitives: primitives, hooks: RuntimeHooks())
        #expect(result.bricks == expected)
    }
}

private func configured(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration) throws -> BrickSearchConfiguration {
    try BrickSearchConfiguration(from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                                 algorithm: configuration.algorithm, mode: configuration.mode,
                                 filters: configuration.filters, workers: parallel.maximumConcurrentTasks,
                                 rangeSize: parallel.rangeSize)
}

@Test func searchCounts() async throws {
    for range in [1...3, 1...240, 45...240, 88...480, 240...240] {
        let expected = referencePairCount(range)
        for method in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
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

private func referencePairCount(_ range: ClosedRange<Edge>) -> Int {
    let squares = Set((1...(range.upperBound * 2)).map { $0 * $0 })
    var count = 0
    for high in range {
        for low in range where low < high && squares.contains(high * high + low * low) {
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
    return result.sorted()
}

@Test func inputValidation() throws {
    #expect(throws: BrickSearchError.invalidEdgeRange) { try BrickSearchConfiguration(from: 0, to: 10) }
    #expect(throws: Never.self) { try BrickSearchConfiguration(from: 1, to: Int(Int32.max)) }
    #expect(throws: BrickSearchError.invalidEdgeRange) { try BrickSearchConfiguration(from: 1, to: EulerCore.maximumEdge + 1) }
    #expect(throws: BrickSearchError.invalidParallelConfiguration) { try RangeConfiguration(rangeSize: 0, maximumConcurrentTasks: 1) }
    #expect(throws: BrickSearchError.invalidParallelConfiguration) { try RangeConfiguration(rangeSize: 1, maximumConcurrentTasks: 0) }
}

@Test("Öffentliche und interne Kantengrenze stimmen überein")
func sharedEdgeLimit() throws {
    let maximum = CoreGlobal.maximumEdge
    #expect(EulerCore.maximumEdge == maximum)
    #expect(try BrickSearchConfiguration(from: maximum, to: maximum).edges == maximum...maximum)
    #expect(throws: BrickSearchError.invalidEdgeRange) {
        try BrickSearchConfiguration(from: maximum, to: maximum + 1)
    }
}

@Test func compareMethodsAndReference() async throws {
    for range in [1...40, 20...80, 40...120, 1...240] {
        let mn = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .euclid)
        let brute = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let expectedCount = referencePairCount(range)
        #expect(try await searchAll(mn).tripletCount == expectedCount)
        #expect(try await searchAll(brute).tripletCount == expectedCount)
        #expect(try await searchAll(mn).bricks == reference(range))
        #expect(try await searchAll(brute).bricks == reference(range))
    }
}

@Test func parallelAndBoundaries() async throws {
    for method in [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian] {
        for range in [1...1000, 100...300, 240...240] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchAll(config).bricks
            if range == 1...1000 { #expect(serial.count == 10) }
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
    let full = try BrickSearchConfiguration(from: 1, to: 240)
    let clipped = try BrickSearchConfiguration(from: 45, to: 240)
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
    let config = try BrickSearchConfiguration(from: 1, to: 3, algorithm: .bruteForce, workers: 3, rangeSize: 1)
    let probe = WorkerProbe(threshold: 3)
    let stream = EulerCore.batches(config, makeWorker: {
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
    let config = try BrickSearchConfiguration(from: 1, to: 10, workers: 1, rangeSize: 1)
    let probe = BatchCancellationProbe()
    let task = Task {
        let stream = EulerCore.batches(config, makeWorker: {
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

private enum BatchTestError: Error { case workerFailed }

@Test("Fehler eines Batch-Workers werden weitergegeben")
func batchWorkerError() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 2, workers: 2, rangeSize: 1)
    let stream = EulerCore.batches(config, makeWorker: {
        { _ in throw BatchTestError.workerFailed }
    })
    await #expect(throws: BatchTestError.self) {
        for try await _ in stream {}
    }
}

@Test func bruteForceFilterCombinations() async throws {
    let combinations: [BrickSearchFilters] = [[], .parity, .residues, [.parity, .residues]]
    for range in [1...50, 1...240, 40...240, 117...300, 240...240] {
        let referenceConfig = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let expectedCount = referencePairCount(range)
        let expected = try await searchAll(referenceConfig).bricks
        let parallel = try RangeConfiguration(rangeSize: 47, maximumConcurrentTasks: 2)
        for filters in combinations {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce, filters: filters)
            #expect(try await searchAll(config).tripletCount == expectedCount)
            #expect(try await searchAll(config).bricks == expected)
            #expect(try await searchAll(try configured(config, parallel: parallel)).bricks == expected)
        }
    }
    let config = try BrickSearchConfiguration(from: 1, to: 1000, algorithm: .bruteForce, filters: [.parity, .residues])
    #expect(try await searchAll(config).bricks.count == 10)
}

@Test func upperEdgeArithmeticAndSmallBoundaryRange() async throws {
    let maximum = EulerCore.maximumEdge
    #expect(UInt64(maximum) * UInt64(maximum) <= UInt64.max / 2)
    #expect(UInt64(maximum + 1) * UInt64(maximum + 1) > UInt64.max / 2)

    // Skaliertes (3, 4, 5)-Paar mit größter Kante knapp unter der Grenze.
    let scale = maximum / 4
    let low = 3 * scale
    let high = 4 * scale
    let config = try BrickSearchConfiguration(from: low, to: maximum, algorithm: .euclid)
    let result = try EuclidSidePairSearch.searchSidePairs(configuration: config, largestEdges: high...high,
                              primitives: [LegPair(high: 4, low: 3)], hooks: RuntimeHooks())
    #expect(result.sidePairCount == 1)
    #expect(Side(high).perfectFaceDiagonal(with: Side(low)) == 5 * scale)

    // Nur wenige Kandidaten am oberen Ende ausführen, keinen großen Suchlauf.
    let narrow = try BrickSearchConfiguration(from: (maximum - 4), to: maximum, algorithm: .bruteForce)
    let expected = try await searchAll(narrow).bricks
    let parallel = try RangeConfiguration(rangeSize: 2, maximumConcurrentTasks: 2)
    #expect(try await searchAll(try configured(narrow, parallel: parallel)).bricks == expected)
}

@Test("Euklid-Parameter mit großen Zwischenwerten bleiben darstellbar")
func directEuclidParameterUpperBound() throws {
    let maximum = EulerCore.maximumEdge
    let m = (maximum + 1) / 2
    let n = m - 1
    let parameters = EuclidParameters(m: m, n: n)
    let pair = parameters.legPair()
    let wideM = UInt128(m)
    let wideN = UInt128(n)
    #expect(UInt128(pair.high.value) == 2 * wideM * wideN)
    #expect(UInt128(pair.low.value) == wideM * wideM - wideN * wideN)
    #expect(pair.low.value == maximum)
    #expect(pair.high.value > maximum)
    #expect(UInt128(pair.high.value) <= UInt128(Int.max))

    var generator = EuclidLegPairGenerator(mStart: m, mEnd: m)
    let first = try generator.next()
    #expect(first != nil)
    #expect(first.map { UInt128($0.high.value) } == wideM * wideM - 1)
    #expect(first.map { UInt128($0.low.value) } == 2 * wideM)
}

@Test func exactPrimitiveGeneratorBound() {
    for edge in Array(1...2000) + [99_999_999, 100_000_000, EulerCore.maximumEdge] {
        let m = EuclidParameters.maximumM(maxEdge: edge)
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
        let actual = try EuclidSidePairSearch.primitivePairs(maxEdge: maximum)
        #expect(Set(actual.map { [$0.high.value, $0.low.value] }) == expected)
        #expect(actual.count == expected.count)
    }
}

@Test("Zahlenvertrag begrenzt Quadrate und Euklid-Zwischenwerte")
func coreNumericBounds() throws {
    let edge = CoreGlobal.maximumEdge
    let square = SquareSum(edge) * SquareSum(edge)
    #expect(!square.addingReportingOverflow(square).overflow)
    let m = EuclidParameters.maximumM(maxEdge: edge)
    let mSquared = m.multipliedReportingOverflow(by: m)
    #expect(!mSquared.overflow)
    let twiceSquared = mSquared.partialValue.multipliedReportingOverflow(by: 2)
    #expect(!twiceSquared.overflow)
    let configuration = try BrickSearchConfiguration(from: edge, to: edge, workers: Int.max, rangeSize: Int.max)
    #expect(configuration.edges == edge...edge)
    #expect(BrickSearchProgress(configuration: configuration).snapshot().totalRanges == 1)
    #expect(throws: BrickSearchError.invalidEdgeRange) {
        try BrickSearchConfiguration(from: 1, to: edge + 1)
    }
}

@Suite("Add-ons über Hooks in allen Suchwegen")
struct SearchHookTests {
    /// Sammelt Fortschrittsmeldungen eines synchronen Suchlaufs.
    private final class Fractions { var values: [Double] = [] }

    /// Vorbereitungen mit fester Abbruchprüfung; außerhalb abgebrochener Tasks erzeugt.
    private struct Prepared: Sendable {
        let primitives: [LegPair]
        let euclidGraph: EuclidDirectSearch.Prepared

        init(_ configuration: BrickSearchConfiguration) throws {
            primitives = try EuclidSidePairSearch.primitivePairs(maxEdge: configuration.edges.upperBound)
            euclidGraph = try EuclidDirectSearch.prepare(aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound)
        }
    }

    /// Führt einen Suchweg direkt mit den angegebenen Hooks aus.
    private func search<H: SearchHooks>(_ configuration: BrickSearchConfiguration, _ range: ClosedRange<Edge>, prepared: Prepared, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        switch (configuration.mode, configuration.algorithm) {
        case (.sidePairs, .euclid):
            return try EuclidSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, primitives: prepared.primitives, hooks: hooks)
        case (.sidePairs, .bruteForce):
            return try BruteForceSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
        case (.sidePairs, .gaussian):
            return try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
        case (.direct, .euclid):
            let result = try EuclidDirectSearch.scan(prepared.euclidGraph, largestEdges: range, hooks: hooks)
            return (result.sidePairCount, result.bricks)
        case (.direct, .gaussian):
            let result = try GaussianDirectSearch.scan(configuration: configuration, largestEdges: range, hooks: hooks)
            return (result.sidePairCount, result.bricks)
        case (.direct, _):
            let bricks = try BruteForceDirectSearch.scan(from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                                                         filters: configuration.filters, largestEdges: range, hooks: hooks)
            return (nil, bricks)
        }
    }

    /// Alle fünf Suchwege, Brute Force mit allen Filterkombinationen.
    private static let configurations: [BrickSearchConfiguration] = {
        let filters: [BrickSearchFilters] = [[], .parity, .residues, [.parity, .residues]]
        var result = [try! BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .euclid),
                      try! BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .gaussian),
                      try! BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .euclid, mode: .direct),
                      try! BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .gaussian, mode: .direct)]
        result += filters.map { try! BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .bruteForce, filters: $0) }
        // Die direkte Brute Force wächst kubisch; ein kleinerer Bereich hält die Testlaufzeit gering.
        result += filters.map { try! BrickSearchConfiguration(from: 44, to: 700, algorithm: .bruteForce, mode: .direct, filters: $0) }
        return result
    }()

    @Test("Alle Hook-Varianten liefern dieselben Ziegel", arguments: configurations)
    func variantsMatch(configuration: BrickSearchConfiguration) throws {
        let range = 300...1_200
        let prepared = try Prepared(configuration)
        let base = try search(configuration, range, prepared: prepared, hooks: NoHooks())
        #expect(base.sidePairCount == nil)
        #expect(!base.bricks.isEmpty)
        let counted = try search(configuration, range, prepared: prepared, hooks: RuntimeHooks())
        #expect(counted.bricks.sorted() == base.bricks.sorted())
        // Direkte Brute Force zählt keine Tripel.
        let countsTriplets = !(configuration.mode == .direct && configuration.algorithm == .bruteForce)
        #expect((counted.sidePairCount != nil) == countsTriplets)
        for cancellation in [false, true] {
            for tripletCount in [false, true] {
                for capacity in [0, 4] {
                    let fractions = Fractions()
                    let hooks = RuntimeHooks(cancellation: cancellation, progress: { fractions.values.append($0) },
                                             tripletCount: tripletCount, sidePairCapacity: capacity)
                    let result = try search(configuration, range, prepared: prepared, hooks: hooks)
                    #expect(result.bricks.sorted() == base.bricks.sorted())
                    #expect(result.sidePairCount == (tripletCount ? counted.sidePairCount : nil))
                    #expect(fractions.values.last == 1)
                    #expect(fractions.values == fractions.values.sorted())
                }
            }
        }
    }

    @Test("Abbruch-Add-on beendet einen laufenden Bereich, ohne Add-on läuft er durch", arguments: configurations)
    func cancellationHook(configuration: BrickSearchConfiguration) async throws {
        let prepared = try Prepared(configuration)
        let checked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try search(configuration, 300...1_200, prepared: prepared, hooks: RuntimeHooks(cancellation: true)).bricks.count
        }
        await #expect(throws: CancellationError.self) { try await checked.value }
        let unchecked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try search(configuration, 300...1_200, prepared: prepared, hooks: RuntimeHooks(cancellation: false)).bricks.count
        }
        #expect(try await unchecked.value > 0)
    }
}

@Suite("Filterstatistik der Brute Force")
struct FilterStatisticsTests {
    private static let filters: [BrickSearchFilters] = [[], .parity, .residues, [.parity, .residues]]

    @Test("SidePairs: Zählwerte sind konsistent und ändern keine Ergebnisse", arguments: filters)
    func sidePairs(filters: BrickSearchFilters) throws {
        let configuration = try BrickSearchConfiguration(from: 44, to: 1_200, algorithm: .bruteForce, filters: filters)
        let plain = RuntimeHooks()
        let base = try BruteForceSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 300...1_200, hooks: plain)
        #expect(plain.filterStatistics == nil)
        let counting = FilterCountingHooks(RuntimeHooks())
        let result = try BruteForceSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 300...1_200, hooks: counting)
        let statistics = try #require(counting.filterStatistics)
        #expect(result.bricks.sorted() == base.bricks.sorted())
        #expect(statistics.candidates == statistics.parityRejected + statistics.residueRejected + statistics.squareChecks)
        #expect(statistics.hits == result.sidePairCount)
        #expect((statistics.parityRejected > 0) == filters.contains(.parity))
        #expect((statistics.residueRejected > 0) == filters.contains(.residues))
    }

    @Test("Direkt: Zählwerte sind konsistent und ändern keine Ergebnisse", arguments: filters)
    func direct(filters: BrickSearchFilters) throws {
        let base = try BruteForceDirectSearch.scan(from: 44, to: 700, filters: filters)
        let counting = FilterCountingHooks(RuntimeHooks())
        let bricks = try BruteForceDirectSearch.scan(from: 44, to: 700, filters: filters, hooks: counting)
        let statistics = try #require(counting.filterStatistics)
        #expect(bricks.sorted() == base.sorted())
        #expect(statistics.parityRejected == 0)
        #expect(statistics.candidates == statistics.residueRejected + statistics.squareChecks)
        #expect(statistics.hits >= 3 * bricks.count)
        #expect((statistics.residueRejected > 0) == filters.contains(.residues))
    }

    @Test("Batches liefern die Statistik nur bei eingeschaltetem Add-on")
    func batches() async throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 600, algorithm: .bruteForce, filters: .parity, workers: 2, rangeSize: 150)
        var total = BrickSearchFilterStatistics()
        var tripletCount = 0
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true, filterStatistics: true)) {
            total = total + (try #require(batch.filterStatistics))
            tripletCount += batch.tripletCount ?? 0
        }
        #expect(total.hits == tripletCount)
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true)) {
            #expect(batch.filterStatistics == nil)
        }
    }
}

@Test("Signposts ändern keine Ergebnisse", arguments: [BrickSearchAlgorithm.euclid, .bruteForce, .gaussian])
func signpostsKeepResults(algorithm: BrickSearchAlgorithm) async throws {
    let configuration = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: algorithm, workers: 2, rangeSize: 250)
    func collect(_ addOns: BrickSearchAddOns) async throws -> ([Brick], Int) {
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
    #expect(plain.0.count == 10)
}

@Suite("Brute-Force-Filter als Typen")
struct BruteForceFilterTypeTests {
    /// Zählt Abweichungen eines Filtertyps von der Laufzeitreferenz `BrickSearchFilters`.
    private struct Mismatches: BruteForceFilterWork {
        let filters: BrickSearchFilters

        func run<F: BruteForceFilter>(_ filter: F.Type) -> Int {
            var count = F.Parity.skipsOddPairs == filters.contains(.parity) ? 0 : 1
            for a in 1...40 {
                for b in 1...40 where F.Parity.allows(a, b) != filters.allowsParity(a, b) { count += 1 }
            }
            for value in SquareSum(0)...SquareSum(512) where F.Residue.allows(value) != filters.allowsSquareCandidate(value) {
                count += 1
            }
            return count
        }
    }

    @Test("Alle vier Kombinationen entsprechen der Laufzeitreferenz",
          arguments: [BrickSearchFilters(), .parity, .residues, [.parity, .residues]])
    func typesMatchRuntime(filters: BrickSearchFilters) throws {
        #expect(try filters.withBruteForceFilter(Mismatches(filters: filters)) == 0)
    }
}

@Suite("Euklid-Erzeugung als Typen")
struct EuclidGeneratorTests {
    @Test("Alle drei Quellen liefern dieselben primitiven Paare", arguments: [1, 4, 5, 100, 1_000, 30_000])
    func sourcesAgree(maxEdge: Edge) throws {
        let reference = try EuclidSidePairSearch.primitivePairs(maxEdge: maxEdge, source: EuclidAllN.self)
        let step = try EuclidSidePairSearch.primitivePairs(maxEdge: maxEdge, source: EuclidOddStep.self)
        let tree = try EuclidSidePairSearch.primitivePairs(maxEdge: maxEdge, source: BerggrenTree.self)
        #expect(Set(step) == Set(reference) && step.count == reference.count)
        #expect(Set(tree) == Set(reference) && tree.count == reference.count)
        #expect(reference.allSatisfy { gcd($0.high.value, $0.low.value) == 1 })
    }

    @Test("Skalierte Paare der Direktsuche sind je Quelle gleich", arguments: [(1, 240), (44, 1_000), (300, 5_000)])
    func scaledPairsAgree(bounds: (Edge, Edge)) throws {
        let reference = try EuclidDirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: EuclidAllN.self)
        #expect(try EuclidDirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: EuclidOddStep.self) == reference)
        #expect(try EuclidDirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1, source: BerggrenTree.self) == reference)
    }
}
