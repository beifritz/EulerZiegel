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
    #expect(Side(3).diagonal(to: Side(4)) == 5)
    #expect(Side(1).diagonal(to: Side(1)) == nil)
    #expect(Side(EulerCore.maximumEdge).diagonal(to: Side(EulerCore.maximumEdge)) == nil)
}

func sidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair]) throws -> SidePairs {
    try searchSidePairs(configuration: configuration, largestEdges: largestEdges, primitives: primitives).pairs
}

@Test("Ziegelprüfung ist unabhängig von der Partnerreihenfolge")
func sidePairPartnerOrder() throws {
    let expected = [Brick(a: 240, b: 117, c: 44)]
    let config = try BrickSearchConfiguration(from: 1, to: 240)
    for partners in [[44, 117, 50], [117, 50, 44], [50, 44, 117]] {
        let primitives = partners.map { LegPair(high: 240, low: $0) }
        let result = try searchSidePairs(configuration: config, largestEdges: 240...240, primitives: primitives)
        #expect(result.bricks == expected)
    }
}

@Test func searchCounts() async throws {
    for range in [1...3, 1...240, 45...240, 88...480, 240...240] {
        let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let pairs = try sidePairs(configuration: config, largestEdges: range, primitives: [])
        let expected = pairs.values.reduce(0) { $0 + $1.count }
        for method in [BrickSearchAlgorithm.euclid, .bruteForce] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await EulerCore.search(config)
            #expect(serial.tripletCount == expected)
            #expect(serial.bricks == reference(range))
            for workers in [1, 3] {
                let options = try RangeConfiguration(rangeSize: 71, maximumConcurrentTasks: workers)
                let parallel = try await SearchDispatcher.search(config, parallel: options)
                #expect(parallel.tripletCount == expected)
                #expect(parallel.bricks == serial.bricks)
            }
        }
    }
}

private func reference(_ range: ClosedRange<Edge>) -> [Brick] {
    var result: [Brick] = []
    let squares = Set((0...(range.upperBound * 2)).map { $0 * $0 })
    for a in range {
        for b in range.lowerBound..<a {
            for c in range.lowerBound..<b {
                if squares.contains(a * a + b * b), squares.contains(a * a + c * c), squares.contains(b * b + c * c) {
                    result.append(Brick(a: a, b: b, c: c))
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
        let mnPairs = try sidePairs(configuration: mn, largestEdges: range, primitives: primitivePairs(maxEdge: range.upperBound))
        let brutePairs = try sidePairs(configuration: brute, largestEdges: range, primitives: [])
        #expect(mnPairs.mapValues { $0.sorted() } == brutePairs.mapValues { $0.sorted() })
        #expect(try await EulerCore.search(mn).bricks == reference(range))
        #expect(try await EulerCore.search(brute).bricks == reference(range))
    }
}

@Test func parallelAndBoundaries() async throws {
    for method in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for range in [1...1000, 100...300, 240...240] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await EulerCore.search(config).bricks
            if range == 1...1000 { #expect(serial.count == 10) }
            for size in [1, 71, 1000] {
                let parallel = try RangeConfiguration(rangeSize: size, maximumConcurrentTasks: 3)
                #expect(try await SearchDispatcher.search(config, parallel: parallel).bricks == serial)
                var ranges: [ClosedRange<Edge>] = []
                for try await result in SearchDispatcher.ranges(config, parallel: parallel) { ranges.append(result.largestEdgeRange) }
                let covered = ranges.flatMap { Array($0) }.sorted()
                #expect(covered == Array(range))
            }
        }
    }
}

@Test func globalLowerBoundAndEarlyExit() async throws {
    let full = try BrickSearchConfiguration(from: 1, to: 240)
    let clipped = try BrickSearchConfiguration(from: 45, to: 240)
    #expect(try await EulerCore.search(full).bricks.contains(Brick(a: 240, b: 117, c: 44)))
    #expect(!(try await EulerCore.search(clipped).bricks).contains(Brick(a: 240, b: 117, c: 44)))
    let options = try RangeConfiguration(rangeSize: 50, maximumConcurrentTasks: 2)
    var count = 0
    for try await _ in SearchDispatcher.ranges(full, parallel: options) {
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

@Test func boundedWorkersAndEarlyExit() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 10, algorithm: .bruteForce)
    let options = try RangeConfiguration(rangeSize: 1, maximumConcurrentTasks: 3)
    let probe = WorkerProbe(threshold: 3)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                await probe.waitUntilStarted()
                try Task.checkCancellation()
                await probe.leave()
                return RangeResult(largestEdgeRange: range, bricks: [])
            } catch {
                await probe.leave()
                throw error
            }
        }
    }
    var iterator = sequence.makeAsyncIterator()
    #expect(try await iterator.next() != nil)
    #expect(await probe.peak == 3)
    #expect(await probe.started == 3)
    #expect(await probe.active == 0)
}

@Test func cancellationDuringActiveWork() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 100_000, algorithm: .bruteForce)
    let options = try RangeConfiguration(rangeSize: 50_000, maximumConcurrentTasks: 2)
    let probe = WorkerProbe(threshold: 2)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                let bricks = try searchSidePairs(configuration: config, largestEdges: range, primitives: []).bricks
                await probe.leave()
                return RangeResult(largestEdgeRange: range, bricks: bricks)
            } catch {
                await probe.leave()
                throw error
            }
        }
    }
    let task = Task {
        var iterator = sequence.makeAsyncIterator()
        return try await iterator.next()
    }
    await probe.waitUntilStarted()
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
    #expect(await probe.active == 0)
}

@Test func bruteForceFilterCombinations() async throws {
    let combinations: [BrickSearchFilters] = [[], .parity, .residues, [.parity, .residues]]
    for range in [1...50, 1...240, 40...240, 117...300, 240...240] {
        let referenceConfig = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let referencePairs = try sidePairs(configuration: referenceConfig, largestEdges: range, primitives: [])
            .mapValues { $0.sorted() }
        let expected = try await EulerCore.search(referenceConfig).bricks
        let parallel = try RangeConfiguration(rangeSize: 47, maximumConcurrentTasks: 2)
        for filters in combinations {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce, filters: filters)
            let pairs = try sidePairs(configuration: config, largestEdges: range, primitives: [])
            #expect(pairs.mapValues { $0.sorted() } == referencePairs)
            #expect(try await EulerCore.search(config).bricks == expected)
            #expect(try await SearchDispatcher.search(config, parallel: parallel).bricks == expected)
        }
    }
    let config = try BrickSearchConfiguration(from: 1, to: 1000, algorithm: .bruteForce, filters: [.parity, .residues])
    #expect(try await EulerCore.search(config).bricks.count == 10)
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
    let pairs = try sidePairs(configuration: config, largestEdges: high...high,
                              primitives: [LegPair(high: 4, low: 3)])
    #expect(pairs[Side(high)] == [Side(low)])
    #expect(Side(high).diagonal(to: Side(low)) == 5 * scale)

    // Nur wenige Kandidaten am oberen Ende ausführen, keinen großen Suchlauf.
    let narrow = try BrickSearchConfiguration(from: (maximum - 4), to: maximum, algorithm: .bruteForce)
    let expected = try await EulerCore.search(narrow).bricks
    let parallel = try RangeConfiguration(rangeSize: 2, maximumConcurrentTasks: 2)
    #expect(try await SearchDispatcher.search(narrow, parallel: parallel).bricks == expected)
}

@Test("Euklid-Parameter an der direkten oberen m-Grenze bleiben darstellbar")
func directEuclidParameterUpperBound() {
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
    let first = generator.next()
    #expect(first != nil)
    #expect(first.map { UInt128($0.high.value) } == wideM * wideM - 1)
    #expect(first.map { UInt128($0.low.value) } == 2 * wideM)
}

@Test func exactPrimitiveGeneratorBound() {
    for edge in Array(1...2000) + [99_999_999, 100_000_000, EulerCore.maximumEdge] {
        let m = primitiveMaxM(maxEdge: edge)
        let limit = 2 * UInt64(edge) * UInt64(edge)
        let square = UInt64(m * m)
        let nextSquare = UInt64((m + 1) * (m + 1))
        #expect(square * square <= limit)
        #expect(nextSquare > limit / nextSquare)
    }
}

@Test func releasesConsumedResultGroup() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 4, algorithm: .bruteForce)
    let options = try RangeConfiguration(rangeSize: 1, maximumConcurrentTasks: 2)
    var iterator = SearchDispatcher.ranges(config, parallel: options).makeAsyncIterator()
    #expect(try await iterator.next() != nil)
    #expect(try await iterator.next() != nil)
    #expect(try await iterator.next() != nil)
    #expect(iterator.pending.count == 2)
    #expect(try await iterator.next() != nil)
    #expect(try await iterator.next() == nil)
    #expect(iterator.pending.isEmpty)
}

@Test func singleWorkerUsesCallingTaskAndStopsOnEarlyExit() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 10, algorithm: .bruteForce)
    let options = try RangeConfiguration(rangeSize: 2, maximumConcurrentTasks: 1)
    let probe = WorkerProbe(threshold: 1)
    let caller = withUnsafeCurrentTask { $0?.hashValue }
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            let current = withUnsafeCurrentTask { $0?.hashValue }
            #expect(current == caller)
            await probe.enter()
            await probe.leave()
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    }
    var seen: [ClosedRange<Edge>] = []
    for try await result in sequence {
        seen.append(result.largestEdgeRange)
        if seen.count == 2 { break }
    }
    #expect(seen == [1...2, 3...4])
    #expect(await probe.started == 2)
    #expect(await probe.active == 0)
}

@Test func singleWorkerCancellationDuringSearch() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 100_000, algorithm: .bruteForce)
    let options = try RangeConfiguration(rangeSize: 100_000, maximumConcurrentTasks: 1)
    let probe = WorkerProbe(threshold: 1)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                let bricks = try searchSidePairs(configuration: config, largestEdges: range, primitives: []).bricks
                await probe.leave()
                return RangeResult(largestEdgeRange: range, bricks: bricks)
            } catch {
                await probe.leave()
                throw error
            }
        }
    }
    let task = Task {
        var iterator = sequence.makeAsyncIterator()
        return try await iterator.next()
    }
    await probe.waitUntilStarted()
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
    #expect(await probe.active == 0)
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
        let actual = try primitivePairs(maxEdge: maximum)
        #expect(Set(actual.map { [$0.high.value, $0.low.value] }) == expected)
        #expect(actual.count == expected.count)
    }
}
