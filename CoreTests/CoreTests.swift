//
//  CoreTests.swift
//  EulerZiegelCoreTests
//

import Testing

@Test func asyncCountsMatchReference() async throws {
    for bounds in [(1, 3), (1, 240), (45, 240), (88, 480)] {
        for strategy in [BrickSearchStrategy.euclid, .bruteForce(parity: .none), .bruteForce(parity: .oddStride)] {
            let expected = EulerCore.runScanWithCounts(from: bounds.0, to: bounds.1, strategy: strategy)
            for workers in [0, 1, 3] {
                let options = workers == 0 ? nil : try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: workers)
                let actual = try await EulerCore.runScanWithCountsAsync(
                    from: bounds.0, to: bounds.1, strategy: strategy, parallel: options
                )
                #expect(actual.bricks == expected.bricks)
                #expect(actual.tripletCount == expected.tripletCount)
            }
        }
    }
}

@Suite("MathCore-Anbindung")
struct MathCoreIntegrationTests {
    @Test("Seriell und parallel entsprechen der unabhängigen Referenz",
          arguments: [(1, 1000), (44, 240), (45, 240), (88, 480), (240, 240)])
    func compare(bounds: (Int, Int)) async throws {
        let expected = EulerCore.runBruteForceScan(
            from: bounds.0, to: bounds.1, parityStrategy: .none
        )
        for strategy in [BrickSearchStrategy.euclid, .bruteForce(parity: .none),
                         .bruteForce(parity: .oddStride)] {
            let serial = try await EulerCore.runScanAsync(
                from: bounds.0, to: bounds.1, strategy: strategy
            )
            #expect(serial == expected)
            for workers in [1, 3] {
                let options = try BrickScanParallelConfiguration(
                    rangeSize: 71, maximumConcurrentTasks: workers
                )
                let parallel = try await EulerCore.runScanAsync(
                    from: bounds.0, to: bounds.1, strategy: strategy, parallel: options
                )
                #expect(parallel == expected)
            }
        }
    }

    @Test("Ungültige Grenzen werden geworfen statt einen Range-Trap auszulösen",
          arguments: [(0, 10), (10, 1), (1, Int.max)])
    func invalidBounds(bounds: (Int, Int)) async {
        await #expect(throws: BrickSearchError.invalidEdgeRange) {
            try await EulerCore.runScanAsync(from: bounds.0, to: bounds.1)
        }
    }

    @Test("Neue Obergrenze mit engem Brute-Force-Bereich")
    func upperBoundary() async throws {
        #expect(EulerCore.maximumEdge == Int(Int32.max))
        let result = try await EulerCore.runScanAsync(
            from: EulerCore.maximumEdge - 4, to: EulerCore.maximumEdge,
            strategy: .bruteForce(parity: .none)
        )
        #expect(result.isEmpty)
    }

    @Test("Task-Abbruch wird durch die Fassade weitergegeben", arguments: [false, true])
    func cancellation(parallel: Bool) async throws {
        let options = parallel
            ? try BrickScanParallelConfiguration(rangeSize: 71, maximumConcurrentTasks: 2)
            : nil
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await EulerCore.runScanAsync(from: 1, to: 1000, parallel: options)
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
    func residueGateAcceptsSquares() {
        for value in [0, 1, 4, 9, 16, 25, 49, 64, 81] {
            #expect(residueGate(value))
        }
    }

    @Test("Residuenfilter verwirft sichere Nichtquadrate")
    func residueGateRejectsNonSquares() {
        for value in [-1, 2, 3, 6, 7, 10] {
            #expect(!residueGate(value))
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
        let expected = EulerCore.generateTriplets(from: bounds.0, to: bounds.1)
            .filter { $0.low >= bounds.0 && $0.high <= bounds.1 }
        let actual = EuclidBrickScanner.generateTriplets(
            aStart: bounds.0, aEnd: bounds.1, bothLegsInRange: true
        )
        #expect(actual == expected)
    }

    @Test("Hypotenuse darf oberhalb der Kantengrenze liegen")
    func hypotenuseIsUnbounded() {
        let triplets = EuclidBrickScanner.generateTriplets(
            aStart: 6, aEnd: 8, bothLegsInRange: true
        )
        #expect(triplets == [Triplet(a: 6, b: 8, c: 10)])
    }

    @Test("Ziegelsuche stimmt auch bei Untergrenzen mit Brute Force überein",
          arguments: [(44, 240), (45, 240), (88, 480)])
    func boundedBricks(bounds: (Int, Int)) {
        #expect(
            EulerCore.runScan(from: bounds.0, to: bounds.1)
                == EulerCore.runBruteForceScan(from: bounds.0, to: bounds.1)
        )
    }
}

@Suite("Suchergebnis mit Anzahlen")
struct BrickScanResultTests {
    @Test("Euclid zählt die verwendbaren Tripel und liefert bekannte Ziegel")
    func euclidCounts() {
        let result = EulerCore.runScanWithCounts(from: 1, to: 240)
        #expect(result.bricks == [Brick(a: 44, b: 117, c: 240)])
        let usableTriplets = EulerCore.generateTriplets(from: 1, to: 240)
            .filter { $0.low >= 1 && $0.high <= 240 }
        #expect(result.tripletCount == usableTriplets.count)
    }

    @Test("Brute Force hat keine Tripelanzahl", arguments: [
        BruteForceParityStrategy.none, .oddStride
    ])
    func bruteForceCounts(parity: BruteForceParityStrategy) {
        let result = EulerCore.runScanWithCounts(
            from: 1, to: 240, strategy: .bruteForce(parity: parity)
        )
        #expect(result.bricks == [Brick(a: 44, b: 117, c: 240)])
        #expect(result.tripletCount == nil)
    }

    @Test("Leere und ungültige Euclid-Bereiche liefern null Tripel",
          arguments: [(1, 2), (0, 10), (10, 1)])
    func emptyCounts(bounds: (Int, Int)) {
        let result = EulerCore.runScanWithCounts(from: bounds.0, to: bounds.1)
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
        let bricks = EulerCore.runScan(from: 1, to: 300)

        #expect(bricks.contains(Brick(a: 44, b: 117, c: 240)))
    }

    @Test("Brute Force findet den kleinsten bekannten Euler-Ziegel")
    func bruteForceFindsKnownEulerBrick() {
        let bricks = EulerCore.runBruteForceScan(from: 1, to: 240)

        #expect(bricks == [Brick(a: 44, b: 117, c: 240)])
    }

    @Test("Brute Force findet exakt zehn Euler-Ziegel bis 1000")
    func bruteForceGoldenCount() {
        let bricks = EulerCore.runBruteForceScan(from: 1, to: 1_000)

        #expect(bricks.count == 10)
    }

    @Test("Paritätsstrategien liefern identische Ergebnisse")
    func bruteForceParityStrategiesAgree() {
        let exhaustive = EulerCore.runBruteForceScan(
            from: 1,
            to: 1_000,
            parityStrategy: .none
        )
        let oddStride = EulerCore.runBruteForceScan(
            from: 1,
            to: 1_000,
            parityStrategy: .oddStride
        )

        #expect(oddStride == exhaustive)
    }

    @Test("Gemeinsame Strategie-API delegiert korrekt")
    func sharedSearchStrategyAPI() {
        let direct = EulerCore.runBruteForceScan(from: 1, to: 240)
        let selected = EulerCore.runScan(
            from: 1,
            to: 240,
            strategy: .bruteForce(parity: .oddStride)
        )

        #expect(selected == direct)
        #expect(
            EulerCore.runScan(from: 1, to: 240)
                == EulerCore.runScan(from: 1, to: 240, strategy: .euclid)
        )
    }

    @Test("Beide Suchstrategien liefern bis 1000 dieselben Ziegel")
    func searchStrategiesAgree() {
        let euclid = EulerCore.runScan(from: 1, to: 1_000, strategy: .euclid)
        let bruteForce = EulerCore.runScan(
            from: 1,
            to: 1_000,
            strategy: .bruteForce(parity: .oddStride)
        )

        #expect(euclid.count == 10)
        #expect(euclid == bruteForce)
    }
}
