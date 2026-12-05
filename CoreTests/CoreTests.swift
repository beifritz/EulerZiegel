//
//  CoreTests.swift
//  EulerZiegelCoreTests
//

import Testing

@Test func exactDiagonalsAtArithmeticBoundaries() throws {
    let maximum = EulerCore.maximumEdge
    #expect(diagonal(3, 4) == 5)
    #expect(diagonal(1, 1) == nil)
    #expect(diagonal(0, 0) == 0)
    #expect(diagonal(1, 2, 2) == 3)
    #expect(diagonal(1, 1, 1) == nil)
    #expect(diagonal(0, 0, 0) == 0)
    let spaceScale = maximum / 2
    #expect(diagonal(spaceScale, 2 * spaceScale, 2 * spaceScale) == 3 * spaceScale)
    let scale = maximum / 4
    #expect(diagonal(3 * scale, 4 * scale) == 5 * scale)
    #expect(diagonal(maximum, maximum, 0) == nil)
    #expect(integerSquareRoot(UInt64.max) == 4_294_967_295)
    let root: UInt64 = 4_000_000_000
    #expect(integralDiagonal(squareSum: root * root) == Int(root))
    #expect(integralDiagonal(squareSum: root * root - 1) == nil)
    #expect(integralDiagonal(squareSum: root * root + 1) == nil)
    #expect(throws: BrickSearchError.invalidEdgeRange) {
        try BrickSearchConfiguration(from: 1, to: maximum + 1)
    }
}

@testable import EulerZiegelCore

@Suite("Core-Suche")
struct CoreIntegrationTests {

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
    let ranges = RangeResults(edges: config.edges, parallel: config.parallel) {
        { range in
            if range.lowerBound == 1 { await gate.wait() }
            return RangeResult(largestEdgeRange: range, bricks: [])
        }
    }
    var iterator = EulerCore.batches(config, ranges: ranges).makeAsyncIterator()
    let first = try await iterator.next()
    #expect(first?.edges == 2...2)
    await gate.release()
    let second = try await iterator.next()
    #expect(second?.edges == 1...1)
}

@Test("Öffentliche Bereichsfolge entspricht der Gesamtsuche")
func streamedSearchMatches() async throws {
    for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
        for mode in [BrickSearchMode.direct, .sidePairs] {
            for workers in [1, 3] {
                let config = try BrickSearchConfiguration(from: 1, to: 300, algorithm: algorithm, mode: mode,
                                                          workers: workers, rangeSize: 71)
                let expected = try await EulerCore.search(config)
                var bricks: [Brick] = []
                var count = 0
                var covered = 0
                for try await batch in EulerCore.batches(config) {
                    bricks.append(contentsOf: batch.bricks)
                    count += batch.tripletCount ?? 0
                    covered += batch.edges.count
                    #expect((batch.tripletCount == nil) == (algorithm == .bruteForce && mode == .direct))
                }
                #expect(bricks.sorted() == expected.bricks)
                #expect(covered == 300)
                if let expectedCount = expected.tripletCount { #expect(count == expectedCount) }
            }
        }
    }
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
            #expect(BrickSearchFilters.residues.allowsSquareCandidate(SquareSum(value)))
        }
    }

    @Test("Residuenfilter verwirft sichere Nichtquadrate")
    func residueFilterRejectsNonSquares() {
        for value in [2, 3, 6, 7, 10, 15] {
            #expect(!BrickSearchFilters.residues.allowsSquareCandidate(SquareSum(value)))
        }
    }

    @Test(
        "Quadratzahlprüfung",
        arguments: [
            (-1, false),
            (0, true),
            (1, true),
            (2, false),
            (81, true),
            (82, false)
        ]
    )
    func squareDetection(input: (Int, Bool)) {
        #expect(isSquare(input.0) == input.1)
    }
}

@Test("Kathetenpaar ist unabhängig von der Eingabereihenfolge kanonisch")
func legPairCanonicalIdentity() {
    let first = LegPair(high: 3, low: 4)
    let second = LegPair(high: 4, low: 3)
    #expect(first == second)
    #expect(first.high == 4)
    #expect(first.low == 3)
    #expect(Set([first, second]).count == 1)
}

@Suite("Euklidische Kathetenpaare")
struct EuclidTripletTests {
    @Test("Parameter erzeugen ein skaliertes Tripel")
    func scaledTriplet() {
        let parameters = EuclidParameters(m: 2, n: 1)

        #expect(parameters.isPrimitiveCondition)
        #expect(parameters.legPair(scale: 3) == LegPair(high: 12, low: 9))
    }

    @Test("Generator liefert die ersten primitiven Tripel")
    func firstPrimitiveTriplets() {
        let triplets = Array(EuclidLegPairGenerator(mStart: 2, mEnd: 4).prefix(3))

        #expect(
            triplets == [
                LegPair(high: 4, low: 3),
                LegPair(high: 12, low: 5),
                LegPair(high: 15, low: 8)
            ]
        )
    }
}

@Test("Kathetenbereichsverträge entsprechen unabhängiger Paaraufzählung")
func legPairsMatchIndependentEnumeration() {
    let squares = Set((1...300).map { $0 * $0 })
    for bounds in [1...4, 6...8, 10...20] {
        for both in [false, true] {
            var expected: Set<LegPair> = []
            for high in 1...200 {
                for low in 1..<high {
                    let inRange = both
                        ? bounds.contains(high) && bounds.contains(low)
                        : bounds.contains(high) || bounds.contains(low)
                    if inRange && squares.contains(high * high + low * low) {
                        expected.insert(LegPair(high: high, low: low))
                    }
                }
            }
            let actual = EuclidDirectSearch.generateLegPairs(
                aStart: bounds.lowerBound, aEnd: bounds.upperBound, bothLegsInRange: both
            )
            #expect(Set(actual) == expected)
            #expect(actual.count == expected.count)
        }
    }
}

@Suite("Skalierungsgrenzen")
struct TripletScaleTests {
    @Test("Begrenzte Skalierung entspricht nachträglichem Kathetenfilter",
          arguments: [(1, 4), (6, 8), (7, 8), (44, 240), (45, 240), (88, 480)])
    func boundedTriplets(bounds: (Edge, Edge)) {
        let expected = EuclidDirectSearch.generateLegPairs(aStart: bounds.0, aEnd: bounds.1)
            .filter { $0.low >= bounds.0 && $0.high <= bounds.1 }
        let actual = EuclidDirectSearch.generateLegPairs(
            aStart: bounds.0, aEnd: bounds.1, bothLegsInRange: true
        )
        #expect(actual == expected)
    }

    @Test("Hypotenuse darf oberhalb der Kantengrenze liegen")
    func hypotenuseIsUnbounded() {
        let triplets = EuclidDirectSearch.generateLegPairs(
            aStart: 6, aEnd: 8, bothLegsInRange: true
        )
        #expect(triplets == [LegPair(high: 8, low: 6)])
    }

    @Test("Ziegelsuche stimmt auch bei Untergrenzen mit Brute Force überein",
          arguments: [(44, 240), (45, 240), (88, 480)])
    func boundedBricks(bounds: (Edge, Edge)) {
        #expect(
            EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1).bricks
                == BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: [])
        )
    }
}

@Suite("Suchergebnis mit Anzahlen")
struct BrickSearchResultTests {
    @Test("Euclid zählt die verwendbaren Tripel und liefert bekannte Ziegel")
    func euclidCounts() {
        let result = EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 240)
        #expect(result.bricks == [Brick(a: 44, b: 117, c: 240)])
        let usableTriplets = EuclidDirectSearch.generateLegPairs(aStart: 1, aEnd: 240)
            .filter { $0.low >= 1 && $0.high <= 240 }
        #expect(result.tripletCount == usableTriplets.count)
    }

    @Test("Leere und ungültige Euclid-Bereiche liefern null Tripel",
          arguments: [(1, 2), (0, 10), (10, 1)])
    func emptyCounts(bounds: (Edge, Edge)) {
        let result = EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1)
        #expect(result.bricks.isEmpty)
        #expect(result.tripletCount == 0)
    }
}

@Suite("Euler-Ziegel")
struct BrickTests {
    @Test("Kanten werden kanonisch sortiert")
    func canonicalOrdering() {
        let brick = Brick(a: 3, b: 10, c: 7)

        #expect(brick.a == 10)
        #expect(brick.b == 7)
        #expect(brick.c == 3)
    }

    @Test("Scan findet den kleinsten bekannten Euler-Ziegel")
    func findsKnownEulerBrick() {
        let bricks = EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 300).bricks

        #expect(bricks.contains(Brick(a: 44, b: 117, c: 240)))
    }

    @Test("Brute Force findet den kleinsten bekannten Euler-Ziegel")
    func bruteForceFindsKnownEulerBrick() {
        let bricks = BruteForceDirectSearch.scan(from: 1, to: 240, filters: [])

        #expect(bricks == [Brick(a: 44, b: 117, c: 240)])
    }

    @Test("Brute Force findet exakt zehn Euler-Ziegel bis 1000")
    func bruteForceGoldenCount() {
        let bricks = BruteForceDirectSearch.scan(from: 1, to: 1_000, filters: [])

        #expect(bricks.count == 10)
    }

}

extension MathHelpersTests {
    @Test func squares() {
        #expect(!isSquare(-1))
        #expect(isSquare(0))
        for root in [1, 2, 100_000_000, 141_421_356, 2_479_000_000, 3_037_000_499] {
            let square = root * root
            #expect(isSquare(square))
            #expect(!isSquare(square + 1))
            if root > 1 { #expect(!isSquare(square - 1)) }
        }
    }

    @Test("Integer-Wurzel bleibt an großen Quadraten und Int.max exakt")
    func squareRootBoundaries() {
        for root in [1, 2, 94_906_265, 100_000_000, 2_479_000_000, 3_037_000_499] {
            let square = root * root
            #expect(integerSquareRoot(square) == root)
            #expect(integerSquareRoot(square - 1) == root - 1)
            #expect(integerSquareRoot(square + 1) == root)
        }
        #expect(integerSquareRoot(0) == 0)
        #expect(integerSquareRoot(Int.max) == 3_037_000_499)
        #expect(!isSquare(Int.max))
        #expect(!isSquare(Int.min))
        for value in (Int.max - 256)...Int.max {
            let root = integerSquareRoot(value)
            #expect(root <= value / root)
            #expect(root + 1 > value / (root + 1))
            #expect(!isSquare(value))
        }
        // Unabhängige Kontrolle über eine kleine, vorab gebildete Quadratmenge.
        let squares = Set((0...100).map { $0 * $0 })
        for value in 0...10_000 {
            #expect(isSquare(value) == squares.contains(value))
        }
    }
}

@Test("Primitivität prüft den gemeinsamen ggT aller drei positiven Kanten")
func brickPrimitivity() {
    #expect(Brick(a: 240, b: 117, c: 44).isPrimitive)
    #expect(!Brick(a: 480, b: 234, c: 88).isPrimitive)
    #expect(Brick(a: 6, b: 10, c: 15).isPrimitive)
    #expect(!Brick(a: 1, b: 1, c: 0).isPrimitive)
    #expect(!Brick(a: 1, b: 1, c: Int.min).isPrimitive)
}
