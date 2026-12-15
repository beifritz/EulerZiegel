//
//  CoreTests.swift
//  EulerZiegelCoreTests
//

import Foundation
import Testing
@testable import EulerZiegelCore

@Test func exactDiagonalsAtArithmeticBoundaries() throws {
    let maximum = EulerCore.maximumEdge
    let scale = maximum / 4
    #expect(Side(3 * scale).perfectFaceDiagonal(with: Side(4 * scale)) == 5 * scale)
    #expect(integerSquareRoot(UInt64.max) == 4_294_967_295)
    let root: UInt64 = 4_000_000_000
    #expect(perfectSquareRoot(root * root) == Int(root))
    #expect(perfectSquareRoot(root * root - 1) == nil)
    #expect(perfectSquareRoot(root * root + 1) == nil)
    #expect(throws: BrickSearchError.invalidEdgeRange) {
        try BrickSearchConfiguration(from: 1, to: maximum + 1)
    }
}

/// Sammelt Batches für Ergebnisvergleiche in den Tests.
struct TestSearchResult {
    let bricks: [Brick]
    let tripletCount: Int?
}

func searchAll(_ configuration: BrickSearchConfiguration) async throws -> TestSearchResult {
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
extension BruteForceDirectSearch {
    static func scan(from lowerBound: Edge, to upperBound: Edge, filters: FilterSet) throws -> [Brick] {
        try scan(from: lowerBound, to: upperBound, options: filters.options, hooks: NoHooks())
    }
}

// Testaufruf der Produktionsschritte für Ergebnisvergleiche; Standardquelle m/n.
extension EuclidDirectSearch {
    static func generateLegPairs(aStart: Edge, aEnd: Edge) throws -> [LegPair] {
        try generateLegPairs(aStart: aStart, aEnd: aEnd, source: EuclidAllN.self)
    }

    static func prepare(aStart: Edge, aEnd: Edge) throws -> Prepared {
        try prepare(aStart: aStart, aEnd: aEnd, source: EuclidAllN.self)
    }

    static func buildBricks(aStart: Edge, aEnd: Edge) throws -> TestSearchResult {
        guard aStart > 0, aStart <= aEnd else { return TestSearchResult(bricks: [], tripletCount: 0) }
        let prepared = try prepare(aStart: aStart, aEnd: aEnd)
        let result = try scan(prepared, largestEdges: aStart...aEnd, hooks: RuntimeHooks())
        return TestSearchResult(bricks: result.bricks, tripletCount: result.sidePairCount)
    }
}

@Suite("Core-Suche")
struct CoreIntegrationTests {

    @Test("Add-ons steuern Fortschritt und Tripelzahl unabhängig",
          arguments: BrickSearchAlgorithm.allCases, BrickSearchMode.allCases)
    func addOns(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) async throws {
        let config = try BrickSearchConfiguration(from: 1, to: 300, algorithm: algorithm, mode: mode, workers: 3, rangeSize: 100)
        let reference = try await searchAll(config)
        for enabled in [false, true] {
            for count in [false, true] {
                let progress = BrickSearchProgress(configuration: config)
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

    @Test("Seitenpaar-Reservierung verändert die Ergebnisse nicht", arguments: BrickSearchAlgorithm.allCases)
    func sidePairCapacity(algorithm: BrickSearchAlgorithm) async throws {
        let config = try BrickSearchConfiguration(from: 1, to: 1000, algorithm: algorithm, mode: .sidePairs, workers: 2, rangeSize: 250)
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
            #expect(error as? BrickSearchError == .invalidSidePairCapacity)
        }
    }

    @Test("Suchergebnisse mit und ohne Fortschritt stimmen überein",
          arguments: BrickSearchAlgorithm.allCases, BrickSearchMode.allCases)
    func optionalProgress(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) async throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 300, algorithm: algorithm, mode: mode,
                                                          workers: 3, rangeSize: 100)
        let progress = BrickSearchProgress(configuration: configuration)
        func batches(_ progress: BrickSearchProgress?) async throws -> [BrickSearchBatch] {
            var result: [BrickSearchBatch] = []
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
          arguments: [(0, 10), (10, 1), (1, Int.max)])
    func invalidBounds(bounds: (Edge, Edge)) {
        #expect(throws: BrickSearchError.invalidEdgeRange) {
            try BrickSearchConfiguration(from: bounds.0, to: bounds.1)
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
    let config = try BrickSearchConfiguration(from: 1, to: 2, workers: 2, rangeSize: 1)
    let makeWorker: @Sendable () throws -> RangeWorker = {
        { range in
            if range.lowerBound == 1 { await gate.wait() }
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    }
    var iterator = EulerCore.batches(config, makeWorker: makeWorker).makeAsyncIterator()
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
            #expect(SquareResidues.allows(SquareSum(value)))
        }
    }

    @Test("Residuenfilter verwirft sichere Nichtquadrate")
    func residueFilterRejectsNonSquares() {
        for value in [2, 3, 6, 7, 10, 15] {
            #expect(!SquareResidues.allows(SquareSum(value)))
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
        let parameters = EuclidParameters(m: 2, n: 1)

        #expect(parameters.isPrimitiveCondition)
        #expect(parameters.legPair() == LegPair(high: 4, low: 3))
    }

    @Test("Generator liefert die ersten primitiven Tripel")
    func firstPrimitiveTriplets() throws {
        var generator = EuclidLegPairGenerator(mStart: 2, mEnd: 4)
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
        let actual = try EuclidDirectSearch.generateLegPairs(aStart: bounds.lowerBound, aEnd: bounds.upperBound)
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
            let actual = try EuclidDirectSearch.generateLegPairs(aStart: minimum, aEnd: maximum)
            #expect(Set(actual) == expected)
            #expect(actual.count == expected.count)
        }
    }
}

@Suite("Skalierungsgrenzen")
struct TripletScaleTests {
    @Test("Hypotenuse darf oberhalb der Kantengrenze liegen")
    func hypotenuseIsUnbounded() throws {
        let triplets = try EuclidDirectSearch.generateLegPairs(
            aStart: 6, aEnd: 8
        )
        #expect(triplets == [LegPair(high: 8, low: 6)])
    }

    @Test("Ziegelsuche stimmt auch bei Untergrenzen mit Brute Force überein",
          arguments: [(44, 240), (45, 240), (88, 480)])
    func boundedBricks(bounds: (Edge, Edge)) throws {
        #expect(
            try EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1).bricks.sorted()
                == (try BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: []).sorted())
        )
    }
}

@Suite("Suchergebnis mit Anzahlen")
struct SearchCountTests {
    @Test("Euclid zählt die verwendbaren Tripel und liefert bekannte Ziegel")
    func euclidCounts() throws {
        let result = try EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 240)
        #expect(result.bricks == [Brick(uncheckedA: 44, b: 117, c: 240)])
        let usableTriplets = try EuclidDirectSearch.generateLegPairs(aStart: 1, aEnd: 240)
            .filter { $0.low.value >= 1 && $0.high.value <= 240 && $0.fitsPrimitiveBrick }
        #expect(result.tripletCount == usableTriplets.count)
    }

    @Test("Leere und ungültige Euclid-Bereiche liefern null Tripel",
          arguments: [(1, 2), (0, 10), (10, 1)])
    func emptyCounts(bounds: (Edge, Edge)) throws {
        let result = try EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1)
        #expect(result.bricks.isEmpty)
        #expect(result.tripletCount == 0)
    }
}

@Suite("Euler-Ziegel")
struct BrickTests {
    @Test("Brick berechnet das Volumen auch nahe der Suchgrenze exakt")
    func volume() throws {
        let small = try #require(Brick(a: 240, b: 117, c: 44))
        #expect(small.volume == 1_235_520)
        let scale = EulerCore.maximumEdge / 240
        let large = try #require(Brick(a: 240 * scale, b: 117 * scale, c: 44 * scale))
        #expect(large.volume == Decimal(1_235_520) * Decimal(scale) * Decimal(scale) * Decimal(scale))
    }

    @Test("Flächentripel eines bekannten Ziegels")
    func faceTriplets() throws {
        let brick = try #require(Brick(a: 44, b: 240, c: 117))
        let triplets = brick.triplets
        #expect(triplets.count == 3)
        #expect(triplets[0].high == 240 && triplets[0].low == 117 && triplets[0].hypotenuse == 267)
        #expect(triplets[1].high == 240 && triplets[1].low == 44 && triplets[1].hypotenuse == 244)
        #expect(triplets[2].high == 117 && triplets[2].low == 44 && triplets[2].hypotenuse == 125)
    }

    @Test("Tripel prüfen Eingaben und ordnen Katheten")
    func tripletValidation() throws {
        let triple = try #require(Triplet(3, 4))
        #expect(triple == Triplet(4, 3))
        #expect(triple.high == 4 && triple.low == 3 && triple.hypotenuse == 5)
        #expect(Triplet(1, 1) == nil)
        #expect(Triplet(0, 4) == nil)
        #expect(Triplet(-3, 4) == nil)
        #expect(Triplet(Int.min, Int.max) == nil)
        #expect(Triplet(EulerCore.maximumEdge + 1, 1) == nil)
        #expect(Triplet(EulerCore.maximumEdge, EulerCore.maximumEdge) == nil)
        let scale = EulerCore.maximumEdge / 4
        #expect(Triplet(3 * scale, 4 * scale)?.hypotenuse == 5 * scale)
    }

    @Test("Öffentlicher Initializer lehnt ungültige Ziegel ab")
    func invalidBrick() {
        #expect(Brick(a: 4, b: 3, c: 1) == nil)
        #expect(Brick(a: 240, b: 117, c: 0) == nil)
        #expect(Brick(a: 240, b: 117, c: -44) == nil)
        #expect(Brick(a: Int.min, b: 1, c: Int.max) == nil)
        #expect(Brick(a: EulerCore.maximumEdge + 1, b: 117, c: 44) == nil)
    }

    @Test("Kanten werden kanonisch sortiert")
    func canonicalOrdering() throws {
        let brick = try #require(Brick(a: 44, b: 240, c: 117))

        #expect(brick.a == 240)
        #expect(brick.b == 117)
        #expect(brick.c == 44)
    }

    @Test("Scan findet den kleinsten bekannten Euler-Ziegel")
    func findsKnownEulerBrick() throws {
        let bricks = try EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 300).bricks

        #expect(bricks.contains(Brick(uncheckedA: 44, b: 117, c: 240)))
    }

    @Test("Brute Force findet den kleinsten bekannten Euler-Ziegel")
    func bruteForceFindsKnownEulerBrick() throws {
        let bricks = try BruteForceDirectSearch.scan(from: 1, to: 240, filters: [])

        #expect(bricks == [Brick(uncheckedA: 44, b: 117, c: 240)])
    }

    @Test("Brute Force findet exakt zehn Euler-Ziegel bis 1000")
    func bruteForceGoldenCount() throws {
        let bricks = try BruteForceDirectSearch.scan(from: 1, to: 1_000, filters: [])

        #expect(bricks.count == 10)
    }

}

extension MathHelpersTests {
    @Test("Integer-Wurzel und Quadratprüfung bleiben an Grenzen exakt")
    func squareRootBoundaries() {
        for root: UInt64 in [1, 2, 94_906_265, 100_000_000, 2_479_000_000, 3_037_000_499, 4_294_967_295] {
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
    /// Alle vier Kombinationen.
    static let combinations: [FilterSet] = [[], .parity, .residues, [.parity, .residues]]

    /// Optionen `parity`/`residues` des Suchwegs.
    var options: BrickSearchOptions {
        var options: BrickSearchOptions = [:]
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
