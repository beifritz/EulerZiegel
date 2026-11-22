import Testing

@Test func searchCounts() async throws {
    for range in [1...3, 1...240, 45...240, 88...480, 240...240] {
        let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let pairs = try sidePairs(configuration: config, largestEdges: range, primitives: [])
        let expected = pairs.values.reduce(0) { $0 + $1.count }
        for method in [BrickSearchAlgorithm.euclid, .bruteForce] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchWithCounts(config)
            #expect(serial.sidePairCount == expected)
            #expect(serial.bricks == reference(range))
            for workers in [1, 3] {
                let options = try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: workers)
                let parallel = try await searchParallelWithCounts(config, parallel: options)
                #expect(parallel.sidePairCount == expected)
                #expect(parallel.bricks == serial.bricks)
            }
        }
    }
}
@testable import EulerZiegelCore

private func reference(_ range: ClosedRange<Int>) -> [Brick] {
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
    #expect(throws: BrickSearchError.invalidEdgeRange) { try BrickSearchConfiguration(from: 1, to: (Int(Int32.max) + 1)) }
    #expect(throws: BrickSearchError.invalidParallelConfiguration) { try BrickScanParallelConfiguration(rangeSize: 0, maximumConcurrentTasks: 1) }
    #expect(throws: BrickSearchError.invalidParallelConfiguration) { try BrickScanParallelConfiguration(rangeSize: 1, maximumConcurrentTasks: 0) }
}

@Test func compareMethodsAndReference() async throws {
    for range in [1...40, 20...80, 40...120, 1...240] {
        let mn = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .euclid)
        let brute = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce)
        let mnPairs = try sidePairs(configuration: mn, largestEdges: range, primitives: primitivePairs(maxEdge: range.upperBound))
        let brutePairs = try sidePairs(configuration: brute, largestEdges: range, primitives: [])
        #expect(mnPairs.mapValues { $0.sorted() } == brutePairs.mapValues { $0.sorted() })
        #expect(try await searchWithCounts(mn).bricks == reference(range))
        #expect(try await searchWithCounts(brute).bricks == reference(range))
    }
}

@Test func parallelAndBoundaries() async throws {
    for method in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for range in [1...1000, 100...300, 240...240] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchWithCounts(config).bricks
            if range == 1...1000 { #expect(serial.count == 10) }
            for size in [1, 71, 1000] {
                let parallel = try BrickScanParallelConfiguration(rangeSize: size, maximumConcurrentTasks: 3)
                #expect(try await searchParallelWithCounts(config, parallel: parallel).bricks == serial)
                var ranges: [ClosedRange<Int>] = []
                for try await result in searchRanges(config, parallel: parallel) { ranges.append(result.largestEdgeRange) }
                let covered = ranges.flatMap { Array($0) }.sorted()
                #expect(covered == Array(range))
            }
        }
    }
}

@Test func cancellation() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 100_000, algorithm: .bruteForce)
    let parallel = try BrickScanParallelConfiguration(rangeSize: 1000, maximumConcurrentTasks: 2)
    let task = Task {
        withUnsafeCurrentTask { $0?.cancel() }
        return try await searchParallelWithCounts(config, parallel: parallel).bricks
    }
    await #expect(throws: CancellationError.self) { try await task.value }
}

@Test func globalLowerBoundAndEarlyExit() async throws {
    let full = try BrickSearchConfiguration(from: 1, to: 240)
    let clipped = try BrickSearchConfiguration(from: 45, to: 240)
    #expect(try await searchWithCounts(full).bricks.contains(Brick(a: 240, b: 117, c: 44)))
    #expect(!(try await searchWithCounts(clipped).bricks).contains(Brick(a: 240, b: 117, c: 44)))
    let options = try BrickScanParallelConfiguration(rangeSize: 50, maximumConcurrentTasks: 2)
    var count = 0
    for try await _ in searchRanges(full, parallel: options) {
        count += 1
        break
    }
    #expect(count == 1)
}

private actor WorkerProbe {
    private(set) var active = 0
    private(set) var peak = 0
    private(set) var started = 0
    private var waiter: CheckedContinuation<Void, Never>?
    private let threshold: Int

    init(threshold: Int) { self.threshold = threshold }

    func enter() {
        active += 1
        started += 1
        peak = max(peak, active)
        if started >= threshold { waiter?.resume(); waiter = nil }
    }

    func leave() { active -= 1 }

    func waitUntilStarted() async {
        if started >= threshold { return }
        await withCheckedContinuation { waiter = $0 }
    }
}

@Test func boundedWorkersAndEarlyExit() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 10, algorithm: .bruteForce)
    let options = try BrickScanParallelConfiguration(rangeSize: 1, maximumConcurrentTasks: 3)
    let probe = WorkerProbe(threshold: 3)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                try await Task.sleep(for: .milliseconds(30))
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
    let options = try BrickScanParallelConfiguration(rangeSize: 50_000, maximumConcurrentTasks: 2)
    let probe = WorkerProbe(threshold: 2)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                let generated = try sidePairs(configuration: config, largestEdges: range, primitives: [])
                let bricks = try scanC(generated)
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
        let expected = try await searchWithCounts(referenceConfig).bricks
        let parallel = try BrickScanParallelConfiguration(rangeSize: 47, maximumConcurrentTasks: 2)
        for filters in combinations {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce, filters: filters)
            let pairs = try sidePairs(configuration: config, largestEdges: range, primitives: [])
            #expect(pairs.mapValues { $0.sorted() } == referencePairs)
            #expect(try await searchWithCounts(config).bricks == expected)
            #expect(try await searchParallelWithCounts(config, parallel: parallel).bricks == expected)
        }
    }
    let config = try BrickSearchConfiguration(from: 1, to: 1000, algorithm: .bruteForce, filters: [.parity, .residues])
    #expect(try await searchWithCounts(config).bricks.count == 10)
}

@Test func upperEdgeArithmeticAndSmallBoundaryRange() async throws {
    let maximum = EulerCore.maximumEdge
    #expect(maximum * maximum <= Int.max / 2)
    #expect((maximum + 1) * (maximum + 1) > Int.max / 2)

    // Skaliertes (3, 4, 5)-Paar mit größter Kante knapp unter der Grenze.
    let scale = maximum / 4
    let low = 3 * scale
    let high = 4 * scale
    let config = try BrickSearchConfiguration(from: low, to: maximum, algorithm: .euclid)
    let pairs = try sidePairs(configuration: config, largestEdges: high...high,
                              primitives: [Pair(high: 4, low: 3)])
    #expect(pairs[high] == [low])
    #expect(isSquare(high * high + low * low))

    // Nur wenige Kandidaten am oberen Ende ausführen, keinen großen Suchlauf.
    let narrow = try BrickSearchConfiguration(from: (maximum - 4), to: maximum, algorithm: .bruteForce)
    let expected = try await searchWithCounts(narrow).bricks
    let parallel = try BrickScanParallelConfiguration(rangeSize: 2, maximumConcurrentTasks: 2)
    #expect(try await searchParallelWithCounts(narrow, parallel: parallel).bricks == expected)
}

@Test func exactPrimitiveGeneratorBound() {
    for edge in Array(1...2000) + [99_999_999, 100_000_000, EulerCore.maximumEdge] {
        let m = primitiveMaxM(maxEdge: edge)
        let limit = 2 * edge * edge
        let square = m * m
        let nextSquare = (m + 1) * (m + 1)
        #expect(square * square <= limit)
        #expect(nextSquare > limit / nextSquare)
    }
}

@Test func releasesConsumedResultGroup() async throws {
    let config = try BrickSearchConfiguration(from: 1, to: 4, algorithm: .bruteForce)
    let options = try BrickScanParallelConfiguration(rangeSize: 1, maximumConcurrentTasks: 2)
    var iterator = searchRanges(config, parallel: options).makeAsyncIterator()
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
    let options = try BrickScanParallelConfiguration(rangeSize: 2, maximumConcurrentTasks: 1)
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
    var seen: [ClosedRange<Int>] = []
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
    let options = try BrickScanParallelConfiguration(rangeSize: 100_000, maximumConcurrentTasks: 1)
    let probe = WorkerProbe(threshold: 1)
    let sequence = RangeResults(edges: config.edges, parallel: options) {
        { range in
            await probe.enter()
            do {
                let sides = try sidePairs(configuration: config, largestEdges: range, primitives: [])
                let bricks = try scanC(sides)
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

@Test func singleWorkerMatchesSerialAndParallel() async throws {
    for method in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for range in [1...1000, 100...300, 1...3] {
            let config = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: method)
            let serial = try await searchWithCounts(config).bricks
            let one = try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: 1)
            let many = try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: 3)
            #expect(try await searchParallelWithCounts(config, parallel: one).bricks == serial)
            #expect(try await searchParallelWithCounts(config, parallel: many).bricks == serial)
        }
    }
}

@Test func primitivePairsMatchIndependentEnumeration() throws {
    for maximum in [1, 3, 4, 40, 240] {
        let squares = Set((0...(2 * maximum)).map { $0 * $0 })
        var expected: Set<[Int]> = []
        for high in 1...maximum {
            for low in 1..<high where gcd(high, low) == 1 {
                if squares.contains(high * high + low * low) { expected.insert([high, low]) }
            }
        }
        let actual = try primitivePairs(maxEdge: maximum)
        #expect(Set(actual.map { [$0.high, $0.low] }) == expected)
        #expect(actual.count == expected.count)
    }
}
