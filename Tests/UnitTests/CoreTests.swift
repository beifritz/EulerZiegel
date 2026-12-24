//
//  CoreTests.swift
//  EulerZiegelCoreTests
//

import Foundation
import Testing
@testable import EulerZiegelCore

@Test("Exakte Flächendiagonale nahe der maximalen Kantenlänge")
func exactDiagonalsAtArithmeticBoundaries() {
    let scale = EulerCore.maximumEdge / 4
    #expect(Side(3 * scale).perfectFaceDiagonal(with: Side(4 * scale)) == 5 * scale)
}

/// Sammelt Batches für Ergebnisvergleiche in den Tests.
struct TestSearchResult {
    let bricks: [Brick]
    let tripletCount: Int?
}

func searchAll(_ configuration: EulerCore.Configuration) async throws -> TestSearchResult {
    try Task.checkCancellation()
    var bricks: [Brick] = []
    var count = 0
    for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true)) {
        bricks.append(contentsOf: batch.bricks)
        count += batch.tripletCount ?? 0
    }
    try Task.checkCancellation()
    let total = configuration.path.addOns.contains(.tripletCount) ? count : nil
    return TestSearchResult(bricks: bricks.sorted(), tripletCount: total)
}

// Referenzaufruf der direkten Brute Force ohne Add-ons.
extension BruteForce.DirectSearch {
    static func scan(from lowerBound: Edge, to upperBound: Edge, filters: FilterSet) throws -> [Brick] {
        try scan(from: lowerBound, to: upperBound, options: filters.options, largestEdges: lowerBound...upperBound, hooks: NoHooks())
    }
}

// Testaufruf der Produktionsschritte für Ergebnisvergleiche; Standardquelle m/n.
extension Euclid.DirectSearch {
    static func generateLegPairs(aStart: Edge, aEnd: Edge) throws -> [LegPair] {
        try generateLegPairs(aStart: aStart, aEnd: aEnd, source: Euclid.AllN.self)
    }

    static func prepare(aStart: Edge, aEnd: Edge) throws -> Prepared {
        try prepare(aStart: aStart, aEnd: aEnd, source: Euclid.AllN.self)
    }

    static func buildBricks(aStart: Edge, aEnd: Edge) throws -> TestSearchResult {
        guard aStart > 0, aStart <= aEnd else { return TestSearchResult(bricks: [], tripletCount: 0) }
        let prepared = try prepare(aStart: aStart, aEnd: aEnd)
        let result = try scan(prepared, largestEdges: aStart...aEnd, hooks: AddOns.RuntimeHooks())
        return TestSearchResult(bricks: result.bricks, tripletCount: result.sidePairCount)
    }
}

@Suite("Core-Suche")
struct CoreIntegrationTests {

    @Test("Add-ons steuern Fortschritt und Tripelzahl unabhängig",
          arguments: EulerCore.Algorithm.allCases, EulerCore.Mode.allCases)
    func addOns(algorithm: EulerCore.Algorithm, mode: EulerCore.Mode) async throws {
        let config = try EulerCore.Configuration(from: 1, to: 300, algorithm: algorithm, mode: mode, workers: 3, rangeSize: 100)
        let reference = try await searchAll(config)
        for enabled in [false, true] {
            for count in [false, true] {
                let progress = EulerCore.Progress(configuration: config)
                var bricks: [Brick] = []
                var counts: [Int?] = []
                for try await batch in EulerCore.batches(config, addOns: .init(enabled: enabled, progress: progress, tripletCount: count)) {
                    bricks += batch.bricks
                    counts.append(batch.tripletCount)
                }
                #expect(bricks.sorted() == reference.bricks)
                let available = enabled && count && config.path.addOns.contains(.tripletCount)
                #expect(counts.allSatisfy { ($0 != nil) == available })
                if available { #expect(counts.compactMap { $0 }.reduce(0, +) == reference.tripletCount) }
                #expect(progress.snapshot().isPreparing == !enabled)
            }
        }
        for try await batch in EulerCore.batches(config) { #expect(batch.tripletCount == nil) }
    }

    @Test("Seitenpaar-Reservierung verändert die Ergebnisse nicht", arguments: EulerCore.Algorithm.allCases)
    func sidePairCapacity(algorithm: EulerCore.Algorithm) async throws {
        let config = try EulerCore.Configuration(from: 1, to: 1000, algorithm: algorithm, mode: .sidePairs, workers: 2, rangeSize: 250)
        let reference = try await searchAll(config)
        for enabled in [false, true] {
            for capacity in [0, 4, 12] {
                var bricks: [Brick] = []
                var count = 0
                for try await batch in EulerCore.batches(config, addOns: .init(enabled: enabled, tripletCount: true, sidePairCapacity: capacity)) {
                    bricks += batch.bricks
                    count += batch.tripletCount ?? 0
                }
                #expect(bricks.sorted() == reference.bricks)
                if enabled { #expect(count == reference.tripletCount) }
            }
        }
        do {
            for try await _ in EulerCore.batches(config, addOns: .init(sidePairCapacity: -1)) {}
            Issue.record("Negative Kapazität wurde angenommen")
        } catch {
            #expect(error as? EulerCore.Error == .invalidSidePairCapacity)
        }
    }

    @Test("Suchergebnisse mit und ohne Fortschritt stimmen überein",
          arguments: EulerCore.Algorithm.allCases, EulerCore.Mode.allCases)
    func optionalProgress(algorithm: EulerCore.Algorithm, mode: EulerCore.Mode) async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 300, algorithm: algorithm, mode: mode,
                                                          workers: 3, rangeSize: 100)
        let progress = EulerCore.Progress(configuration: configuration)
        func batches(_ progress: EulerCore.Progress?) async throws -> [EulerCore.Batch] {
            var result: [EulerCore.Batch] = []
            for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, progress: progress, tripletCount: true)) {
                result.append(batch)
            }
            return result.sorted { $0.edges.lowerBound < $1.edges.lowerBound }
        }
        let without = try await batches(nil)
        let with = try await batches(progress)
        #expect(without.map(\.edges) == with.map(\.edges))
        #expect(without.map { $0.bricks.sorted() } == with.map { $0.bricks.sorted() })
        #expect(without.map(\.tripletCount) == with.map(\.tripletCount))
        let snapshot = progress.snapshot()
        #expect(!snapshot.isPreparing)
        #expect(snapshot.completedRanges == snapshot.totalRanges)
        #expect(snapshot.searchFraction == 1)
    }

    @Test("Ungültige Grenzen werden geworfen statt einen Range-Trap auszulösen",
          arguments: [(0, 10), (10, 1), (1, EulerCore.maximumEdge + 1), (1, Int.max)])
    func invalidBounds(bounds: (Edge, Edge)) {
        #expect(throws: EulerCore.Error.invalidEdgeRange(start: bounds.0, end: bounds.1)) {
            try EulerCore.Configuration(from: bounds.0, to: bounds.1)
        }
    }

}


private actor StreamTestGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private var released = false
    func wait() async {
        if released { return }
        await withCheckedContinuation { continuation = $0 }
    }
    func release() {
        released = true
        continuation?.resume()
        continuation = nil
    }
}

@Test("Schneller Bereich wird vor einem blockierten Worker geliefert")
func streamingDoesNotWaitForGroup() async throws {
    let gate = StreamTestGate()
    let config = try EulerCore.Configuration(from: 1, to: 2, workers: 2, rangeSize: 1)
    let makeWorker: @Sendable () throws -> RangeWorker = {
        { range in
            if range.lowerBound == 1 { await gate.wait() }
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    }
    var iterator = RangeExecutor.start(config, makeWorker: makeWorker).stream.makeAsyncIterator()
    let first = try await iterator.next()
    #expect(first?.edges == 2...2)
    await gate.release()
    let second = try await iterator.next()
    #expect(second?.edges == 1...1)
}

@Suite("Mathematische Hilfsfunktionen")
struct MathHelpersTests {
    @Test(
        "Größter gemeinsamer Teiler",
        arguments: [
            (48, 18, 6),
            (-48, 18, 6),
            (0, 7, 7),
            (0, 0, 0)
        ]
    )
    func greatestCommonDivisor(input: (Int, Int, Int)) {
        #expect(gcd(input.0, input.1) == input.2)
    }

    @Test("Residuenfilter akzeptiert Quadrate")
    func residueFilterAcceptsSquares() {
        for value in [0, 1, 4, 9, 16, 25, 49, 64, 81] {
            #expect(BruteForce.SquareResidues.allows(SquareSum(value)))
        }
    }

    @Test("Residuenfilter verwirft sichere Nichtquadrate")
    func residueFilterRejectsNonSquares() {
        for value in [2, 3, 6, 7, 10, 15] {
            #expect(!BruteForce.SquareResidues.allows(SquareSum(value)))
        }
    }


}

@Test("Kathetenpaar ist unabhängig von der Eingabereihenfolge kanonisch")
func legPairCanonicalIdentity() {
    let first = LegPair(high: 3, low: 4)
    let second = LegPair(high: 4, low: 3)
    #expect(first == second)
    #expect(first.high.value == 4)
    #expect(first.low.value == 3)
    #expect(Set([first, second]).count == 1)
}

@Suite("Euklidische Kathetenpaare")
struct EuclidTripletTests {
    @Test("Parameter erzeugen ein primitives Tripel")
    func scaledTriplet() {
        let parameters = Euclid.Parameters(m: 2, n: 1)

        #expect(parameters.isPrimitiveCondition)
        #expect(parameters.legPair() == LegPair(high: 4, low: 3))
    }

    @Test("Generator liefert die ersten primitiven Tripel")
    func firstPrimitiveTriplets() throws {
        var generator = Euclid.LegPairGenerator(mStart: 2, mEnd: 4)
        let triplets = try (0..<3).compactMap { _ in try generator.next() }

        #expect(
            triplets == [
                LegPair(high: 4, low: 3),
                LegPair(high: 12, low: 5),
                LegPair(high: 15, low: 8)
            ]
        )
    }
}

@Test("Kathetenpaare entsprechen unabhängiger Paaraufzählung")
func legPairsMatchIndependentEnumeration() throws {
    let squares = Set((1...300).map { $0 * $0 })
    for bounds in [1...4, 6...8, 10...20] {
        var expected: Set<LegPair> = []
        for high in bounds {
            for low in bounds where low < high && squares.contains(high * high + low * low) {
                expected.insert(LegPair(high: high, low: low))
            }
        }
        let actual = try Euclid.DirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound)
        #expect(Set(actual) == expected)
        #expect(actual.count == expected.count)
    }
}

@Test("Euklid-Tripel stimmen an Parametergrenzen mit unabhängiger Aufzählung überein")
func legPairsAtParameterBoundaries() throws {
    for maximum in [3, 4, 5, 6, 8, 12, 15, 20, 40, 100, 240, 400] {
        let squares = Set((0...(2 * maximum)).map { $0 * $0 })
        for minimum in Set([1, max(1, maximum / 4), max(1, maximum / 2), maximum]) {
            var expected: Set<LegPair> = []
            for high in minimum...maximum {
                for low in minimum..<high where squares.contains(high * high + low * low) {
                    expected.insert(LegPair(high: high, low: low))
                }
            }
            let actual = try Euclid.DirectSearch.generateLegPairs(aStart: minimum, aEnd: maximum)
            #expect(Set(actual) == expected)
            #expect(actual.count == expected.count)
        }
    }
}

@Suite("Skalierungsgrenzen")
struct TripletScaleTests {
    @Test("Hypotenuse darf oberhalb der Kantengrenze liegen")
    func hypotenuseIsUnbounded() throws {
        let triplets = try Euclid.DirectSearch.generateLegPairs(
            aStart: 6, aEnd: 8
        )
        #expect(triplets == [LegPair(high: 8, low: 6)])
    }

    @Test("Ziegelsuche stimmt auch bei Untergrenzen mit Brute Force überein",
          arguments: [(1, 300), (44, 240), (45, 240), (88, 480)])
    func boundedBricks(bounds: (Edge, Edge)) throws {
        #expect(
            try Euclid.DirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1).bricks.sorted()
                == (try BruteForce.DirectSearch.scan(from: bounds.0, to: bounds.1, filters: []).sorted())
        )
    }
}

@Suite("Suchergebnis mit Anzahlen")
struct SearchCountTests {
    @Test("Euclid zählt die verwendbaren Tripel und liefert bekannte Ziegel")
    func euclidCounts() throws {
        let result = try Euclid.DirectSearch.buildBricks(aStart: 1, aEnd: 240)
        #expect(result.bricks == [Brick(uncheckedA: 44, b: 117, c: 240)])
        let usableTriplets = try Euclid.DirectSearch.generateLegPairs(aStart: 1, aEnd: 240)
            .filter { $0.low.value >= 1 && $0.high.value <= 240 && $0.fitsPrimitiveBrick }
        #expect(result.tripletCount == usableTriplets.count)
    }

    @Test("Leere Euclid-Bereiche liefern null Tripel",
          arguments: [(1, 2), (1, 1), (4, 4)])
    func emptyCounts(bounds: (Edge, Edge)) throws {
        let result = try Euclid.DirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1)
        #expect(result.bricks.isEmpty)
        #expect(result.tripletCount == 0)
    }
}

@Suite("Euler-Ziegel")
struct BrickTests {
    @Test("Ungültige Kanten werden an jeder Position abgelehnt")
    func brickBounds() {
        for invalid in [Int.min, -44, 0, EulerCore.maximumEdge + 1, Int.max] {
            #expect(Brick(a: invalid, b: 240, c: 117) == nil)
            #expect(Brick(a: 240, b: invalid, c: 117) == nil)
            #expect(Brick(a: 240, b: 117, c: invalid) == nil)
        }
        // Positive Kanten mit nur einer ganzzahligen Flächendiagonale.
        #expect(Brick(a: 4, b: 3, c: 1) == nil)
    }

    @Test("Kanten werden kanonisch sortiert")
    func canonicalOrdering() throws {
        let brick = try #require(Brick(a: 44, b: 240, c: 117))

        #expect(brick == Brick(a: 240, b: 117, c: 44))
        #expect(brick.a == 240)
        #expect(brick.b == 117)
        #expect(brick.c == 44)
    }

    @Test("Brute Force findet den kleinsten bekannten Euler-Ziegel")
    func bruteForceFindsKnownEulerBrick() throws {
        let bricks = try BruteForce.DirectSearch.scan(from: 1, to: 240, filters: [])

        #expect(bricks == [Brick(uncheckedA: 44, b: 117, c: 240)])
    }

    @Test("Brute Force findet exakt zehn Euler-Ziegel bis 1000")
    func bruteForceGoldenCount() throws {
        let bricks = try BruteForce.DirectSearch.scan(from: 1, to: 1_000, filters: [])

        #expect(bricks.count == 10)
    }

}

extension MathHelpersTests {
    @Test("Integer-Wurzel und Quadratprüfung bleiben an Grenzen exakt")
    func squareRootBoundaries() {
        for root: UInt64 in [1, 2, 94_906_265, 100_000_000, 2_479_000_000, 3_037_000_499, 4_000_000_000, 4_294_967_295] {
            let square = root * root
            #expect(integerSquareRoot(square) == root)
            #expect(integerSquareRoot(square - 1) == root - 1)
            #expect(integerSquareRoot(square + 1) == root)
            #expect(perfectSquareRoot(square) == Int(root))
            if root > 1 { #expect(perfectSquareRoot(square - 1) == nil) }
            #expect(perfectSquareRoot(square + 1) == nil)
        }
        #expect(integerSquareRoot(UInt64(0)) == 0)
        #expect(integerSquareRoot(UInt64.max) == 4_294_967_295)
        #expect(perfectSquareRoot(UInt64.max) == nil)
        var state: UInt64 = 0x1234_5678_9abc_def0
        for _ in 0..<20_000 {
            state = state &* 6_364_136_223_846_793_005 &+ 1
            let root = state >> 32
            let square = root * root
            #expect(perfectSquareRoot(square) == Int(root))
            if root > 1 { #expect(perfectSquareRoot(square - 1) == nil) }
            if square < UInt64.max { #expect(perfectSquareRoot(square + 1) == (root == 0 ? 1 : nil)) }
        }
        let squares = Set((0...100).map { $0 * $0 })
        for value in 0...10_000 {
            #expect((perfectSquareRoot(SquareSum(value)) != nil) == squares.contains(value))
        }
    }
}

@Test("Primitivität prüft den gemeinsamen ggT aller drei positiven Kanten")
func brickPrimitivity() throws {
    #expect(try #require(Brick(a: 240, b: 117, c: 44)).isPrimitive)
    #expect(!(try #require(Brick(a: 480, b: 234, c: 88))).isPrimitive)
}

@Test("Quadratprüfung an der Double-Grenze")
func squareRootDoubleBoundary() {
    let limit: UInt64 = 1 << 53
    for value in (limit - 1000)...(limit + 1000) {
        let root = integerSquareRoot(value)
        let expected = root * root == value ? Int(root) : nil
        #expect(perfectSquareRoot(value) == expected)
    }
    for root: UInt64 in [94_906_264, 94_906_265, 94_906_266, 4_294_967_295] {
        let square = root * root
        #expect(perfectSquareRoot(square) == Int(root))
        #expect(perfectSquareRoot(square - 1) == nil)
        if square < UInt64.max { #expect(perfectSquareRoot(square + 1) == nil) }
    }
}

/// Testhilfe: Brute-Force-Filter als Menge, übersetzt in Suchweg-Optionen;
/// zugleich Laufzeitreferenz für die Filtertypen.
struct FilterSet: OptionSet, Sendable, Hashable {
    let rawValue: UInt8
    static let parity = FilterSet(rawValue: 1)
    static let residues = FilterSet(rawValue: 2)
    static let lowerBound = FilterSet(rawValue: 4)
    static let combinations = (UInt8(0)...7).map { FilterSet(rawValue: $0) }

    /// Die Unterkante ist im Suchweg standardmäßig aktiv.
    var options: EulerCore.Options {
        var options: EulerCore.Options = [:]
        options["lowerBound"] = contains(.lowerBound) ? "on" : "off"
        if contains(.parity) { options["parity"] = "on" }
        if contains(.residues) { options["residues"] = "on" }
        return options
    }

    func allowsParity(_ a: Edge, _ b: Edge) -> Bool {
        !contains(.parity) || a & 1 == 0 || b & 1 == 0
    }

    func allowsSquareCandidate(_ value: SquareSum) -> Bool {
        guard contains(.residues) else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}

@Test("Aktive Bereiche ab dem Start bis zum Abschluss oder Abbruch")
func activeProgressRanges() throws {
    let configuration = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
    let progress = EulerCore.Progress(configuration: configuration)
    progress.started()
    progress.prepared()
    progress.update(range: 1...100, fraction: 0)
    progress.update(range: 101...200, fraction: 0.5)
    let snapshot = progress.snapshot()
    #expect(snapshot.activeFractions == [1: 0, 101: 0.5])
    #expect(Set(snapshot.activeDurations.keys) == snapshot.activeRanges)
    #expect(snapshot.completedEdges == 0)
    #expect(snapshot.activeRanges == [1, 101])
    #expect(snapshot.searchFraction == 0.5 / 3)
    progress.update(range: 101...200, fraction: 1)
    let frozen = try #require(progress.snapshot().activeDurations[101])
    progress.update(range: 101...200, fraction: 1)
    let waiting = progress.snapshot()
    #expect(waiting.activeDurations[101] == frozen)
    #expect(waiting.completedRanges == 0)
    #expect(waiting.activeFractions[101] == 1)
    progress.finished(range: 101...200)
    #expect(progress.snapshot().activeRanges == [1])
    #expect(progress.snapshot().activeDurations[101] == nil)
    #expect(progress.snapshot().completedEdges == 100)
    progress.ended()
    #expect(snapshot.activeFractions[101] == 0.5)
    #expect(progress.snapshot().activeFractions.isEmpty)
    #expect(progress.snapshot().activeDurations.isEmpty)
    #expect(progress.snapshot().activeRanges.isEmpty)
    #expect(progress.snapshot().completedRanges == 1)
}

/// Die Frist schützt vor Hängern. Im parallelen Gesamtlauf kann schon das
/// Einplanen des Produzenten und der GUI-Fortsetzung mehrere Sekunden dauern.
func waitForPause(_ control: EulerCore.RunControl) async throws {
    let deadline = ContinuousClock.now + .seconds(90)
    while control.state == .requested && ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
    try #require(control.state == .paused)
}

@Suite("Pause an Paketgrenzen", .timeLimit(.minutes(1)))
struct RunControlTests {
    @Test("Offene Teilstücke zählen bis zur Pause herunter")
    func outstandingChunks() {
        let control = EulerCore.RunControl()
        #expect(control.reserve())
        #expect(control.reserve())
        #expect(control.outstandingChunks == 2)
        control.pause()
        #expect(!control.reserve())
        control.delivered()
        #expect(control.outstandingChunks == 1)
        control.delivered()
        #expect(control.outstandingChunks == 0)
    }

    @Test("Vorbereitung und zwei Pausen erhalten alle Pakete und die aktive Zeit", arguments: [1, 4])
    func repeatedPause(workers: Int) async throws {
        // Langer Takt: Jedes Paket bleibt ein Teilstück, auch wenn der Probe-Worker unter Last wartet.
        let config = try EulerCore.Configuration(from: 1, to: 500, workers: workers, rangeSize: 50, tick: .seconds(60))
        let control = EulerCore.RunControl()
        let progress = EulerCore.Progress(configuration: config)
        let probe = WorkerProbe(threshold: workers)
        let run = RangeExecutor.start(config, makeWorker: {
            control.pause()
            return { range in
                if range.lowerBound <= workers * 50 {
                    await probe.enter()
                    await probe.waitUntilStarted()
                    control.pause()
                    await probe.leave()
                }
                return RangeResult(largestEdgeRange: range, bricks: [])
            }
        }, progress: progress, control: control)
        defer { run.task.cancel() }
        var ranges: [ClosedRange<Edge>] = []
        var iterator = run.stream.makeAsyncIterator()
        let deadline = ContinuousClock.now + .seconds(90)
        while control.state == .running && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        try await waitForPause(control)
        #expect(progress.snapshot().completedRanges == 0)
        control.resume()
        while let batch = try await iterator.next() {
            ranges.append(batch.edges)
            if ranges.count == 1 {
                #expect(control.state == .requested)
                try await Task.sleep(for: .milliseconds(10))
                #expect(control.state == .requested)
            }
            control.delivered()
            if ranges.count == workers {
                try await waitForPause(control)
                let frozen = progress.snapshot()
                try await Task.sleep(for: .milliseconds(20))
                #expect(progress.snapshot().elapsed == frozen.elapsed)
                #expect(progress.snapshot().searchDuration == frozen.searchDuration)
                #expect(frozen.completedRanges == workers)
                control.resume()
            }
        }
        #expect(ranges.flatMap { Array($0) }.sorted() == Array(1...500))
    }

    @Test("Stop weckt die Pause ohne Fortschritts-Add-on")
    func cancelPaused() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 500)
        let control = EulerCore.RunControl()
        control.pause()
        let task = Task {
            try await EulerCore.forEachBatch(config, addOns: .init(), control: control) { _ in
                Issue.record("Paket während Pause")
            }
        }
        defer { task.cancel() }
        try await waitForPause(control)
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(control.state == .ended)
    }

    @Test("Fortsetzen während der letzten Tabellenübernahme verwirft die alte Pausenbestätigung")
    func resumeWhileDraining() async throws {
        let entered = StreamTestGate()
        let release = StreamTestGate()
        let control = EulerCore.RunControl {
            await entered.release()
            await release.wait()
        }
        let config = try EulerCore.Configuration(from: 1, to: 500, workers: 2, rangeSize: 50)
        control.pause()
        let task = Task {
            var bricks: [Brick] = []
            try await EulerCore.forEachBatch(config, addOns: .init(), control: control) { bricks += $0.bricks }
            return bricks.sorted()
        }
        await entered.wait()
        #expect(control.state == .requested)
        control.resume()
        await release.release()
        let reference = try await searchAll(config)
        #expect(try await task.value == reference.bricks)
        #expect(control.state == .ended)
    }

    @Test("Eine zurückgenommene Pause und das letzte Paket blockieren den Abschluss nicht")
    func lastPackage() async throws {
        let config = try EulerCore.Configuration(from: 1, to: 500)
        let control = EulerCore.RunControl()
        control.pause()
        control.resume()
        #expect(control.state == .running)
        var bricks: [Brick] = []
        try await EulerCore.forEachBatch(config, addOns: .init(), control: control) { batch in
            control.pause()
            bricks += batch.bricks
        }
        #expect(control.state == .ended)
        #expect(try await searchAll(config).bricks == bricks.sorted())
    }
}
