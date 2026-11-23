//
//  CoreTests.swift
//  EulerZiegelCoreTests
//

import Testing

@Test func asyncCountsMatchReference() async throws {
    for bounds in [(1, 3), (1, 240), (45, 240), (88, 480)] {
        let expected = EuclidDirectSearch.buildBricks(aStart: bounds.0, aEnd: bounds.1)
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for workers in [1, 3] {
                let config = try BrickSearchConfiguration(
                    from: bounds.0, to: bounds.1, algorithm: algorithm, workers: workers, rangeSize: 71
                )
                let actual = try await EulerCore.search(config)
                #expect(actual.bricks == expected.bricks)
                #expect(actual.tripletCount == expected.tripletCount)
            }
        }
    }
}

@Suite("Core-Suche")
struct CoreIntegrationTests {
    @Test("Seriell und parallel entsprechen der unabhängigen Referenz",
          arguments: [(1, 1000), (44, 240), (45, 240), (88, 480), (240, 240)])
    func compare(bounds: (Int, Int)) async throws {
        let expected = BruteForceDirectSearch.scan(from: bounds.0, to: bounds.1, filters: [])
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            for workers in [1, 3] {
                let config = try BrickSearchConfiguration(
                    from: bounds.0, to: bounds.1, algorithm: algorithm, workers: workers, rangeSize: 71
                )
                #expect(try await EulerCore.search(config).bricks == expected)
            }
        }
    }

    @Test("Ungültige Grenzen werden geworfen statt einen Range-Trap auszulösen",
          arguments: [(0, 10), (10, 1), (1, Int.max)])
    func invalidBounds(bounds: (Int, Int)) {
        #expect(throws: BrickSearchError.invalidEdgeRange) {
            try BrickSearchConfiguration(from: bounds.0, to: bounds.1)
        }
    }

    @Test("Neue Obergrenze mit engem Brute-Force-Bereich")
    func upperBoundary() async throws {
        #expect(EulerCore.maximumEdge == Int(Int32.max))
        let config = try BrickSearchConfiguration(
            from: EulerCore.maximumEdge - 4, to: EulerCore.maximumEdge, algorithm: .bruteForce
        )
        #expect(try await EulerCore.search(config).bricks.isEmpty)
    }

    @Test("Task-Abbruch wird durch die Fassade weitergegeben", arguments: [1, 2])
    func cancellation(workers: Int) async throws {
        let config = try BrickSearchConfiguration(from: 1, to: 1000, workers: workers, rangeSize: 71)
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await EulerCore.search(config)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

@testable import EulerZiegelCore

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
            #expect(BrickSearchFilters.residues.allowsSquareCandidate(value))
        }
    }

    @Test("Residuenfilter verwirft sichere Nichtquadrate")
    func residueFilterRejectsNonSquares() {
        for value in [2, 3, 6, 7, 10, 15] {
            #expect(!BrickSearchFilters.residues.allowsSquareCandidate(value))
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

@Suite("Euklidische Tripel")
struct EuclidTripletTests {
    @Test("Parameter erzeugen ein skaliertes Tripel")
    func scaledTriplet() {
        let parameters = EuclidParameters(m: 2, n: 1)

        #expect(parameters.isPrimitiveCondition)
        #expect(parameters.triplet(scale: 3) == Triplet(a: 9, b: 12, c: 15))
    }

    @Test("Generator liefert die ersten primitiven Tripel")
    func firstPrimitiveTriplets() {
        let triplets = Array(EuclidTripletGenerator(mStart: 2, mEnd: 4).prefix(3))

        #expect(
            triplets == [
                Triplet(a: 3, b: 4, c: 5),
                Triplet(a: 5, b: 12, c: 13),
                Triplet(a: 15, b: 8, c: 17)
            ]
        )
    }
}

@Suite("Skalierungsgrenzen")
struct TripletScaleTests {
    @Test("Begrenzte Skalierung entspricht nachträglichem Kathetenfilter",
          arguments: [(1, 4), (6, 8), (7, 8), (44, 240), (45, 240), (88, 480)])
    func boundedTriplets(bounds: (Int, Int)) {
        let expected = EuclidDirectSearch.generateTriplets(aStart: bounds.0, aEnd: bounds.1)
            .filter { $0.low >= bounds.0 && $0.high <= bounds.1 }
        let actual = EuclidDirectSearch.generateTriplets(
            aStart: bounds.0, aEnd: bounds.1, bothLegsInRange: true
        )
        #expect(actual == expected)
    }

    @Test("Hypotenuse darf oberhalb der Kantengrenze liegen")
    func hypotenuseIsUnbounded() {
        let triplets = EuclidDirectSearch.generateTriplets(
            aStart: 6, aEnd: 8, bothLegsInRange: true
        )
        #expect(triplets == [Triplet(a: 6, b: 8, c: 10)])
    }

    @Test("Ziegelsuche stimmt auch bei Untergrenzen mit Brute Force überein",
          arguments: [(44, 240), (45, 240), (88, 480)])
    func boundedBricks(bounds: (Int, Int)) {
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
        let usableTriplets = EuclidDirectSearch.generateTriplets(aStart: 1, aEnd: 240)
            .filter { $0.low >= 1 && $0.high <= 240 }
        #expect(result.tripletCount == usableTriplets.count)
    }

    @Test("Brute Force hat keine Tripelanzahl", arguments: [
        BrickSearchFilters(), .parity, .residues, [.parity, .residues]
    ])
    func bruteForceCounts(filters: BrickSearchFilters) async throws {
        let result = try await EulerCore.search(BrickSearchConfiguration(
            from: 1, to: 240, algorithm: .bruteForce, mode: .direct, filters: filters
        ))
        #expect(result.bricks == [Brick(a: 44, b: 117, c: 240)])
        #expect(result.tripletCount == nil)
    }

    @Test("Leere und ungültige Euclid-Bereiche liefern null Tripel",
          arguments: [(1, 2), (0, 10), (10, 1)])
    func emptyCounts(bounds: (Int, Int)) {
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

    @Test("Paritätsstrategien liefern identische Ergebnisse")
    func bruteForceParityStrategiesAgree() {
        let exhaustive = BruteForceDirectSearch.scan(
            from: 1,
            to: 1_000,
            filters: []
        )
        let oddStride = BruteForceDirectSearch.scan(
            from: 1,
            to: 1_000,
            filters: .parity
        )

        #expect(oddStride == exhaustive)
    }

    @Test("Öffentliche Suche delegiert an die direkten Referenzen")
    func directSearchAPI() async throws {
        for algorithm in [BrickSearchAlgorithm.euclid, .bruteForce] {
            let configuration = try BrickSearchConfiguration(from: 1, to: 240, algorithm: algorithm, mode: .direct)
            let actual = try await EulerCore.search(configuration)
            let reference = algorithm == .euclid
                ? EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 240).bricks
                : BruteForceDirectSearch.scan(from: 1, to: 240, filters: [])
            #expect(actual.bricks == reference)
        }
    }

    @Test("Beide Suchstrategien liefern bis 1000 dieselben Ziegel")
    func searchStrategiesAgree() {
        let euclid = EuclidDirectSearch.buildBricks(aStart: 1, aEnd: 1_000).bricks
        let bruteForce = BruteForceDirectSearch.scan(
            from: 1,
            to: 1_000, filters: .parity)

        #expect(euclid.count == 10)
        #expect(euclid == bruteForce)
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
