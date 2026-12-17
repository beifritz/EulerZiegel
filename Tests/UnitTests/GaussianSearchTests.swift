import Testing
@testable import EulerZiegelCore

@Suite("Gaußsche Zahlen")
struct GaussIntTests {
    @Test("Rechenregeln und Quadrat")
    func arithmetic() {
        let w = GaussInt(re: 2, im: 1)
        #expect(w.squared() == GaussInt(re: 3, im: 4))
        #expect(w * w.conjugate == GaussInt(re: 5, im: 0))
        #expect(w.norm == 5)
        #expect(w.legPair() == LegPair(high: 4, low: 3))
        #expect(w.legPair(scale: 3) == LegPair(high: 12, low: 9))
    }

    @Test("Norm ist multiplikativ")
    func multiplicativeNorm() {
        let values = (-4...4).flatMap { re in (-4...4).map { GaussInt(re: re, im: $0) } }
        for x in values {
            for y in values {
                #expect((x * y).norm == x.norm * y.norm)
            }
        }
    }

    @Test("Primitive Erzeuger entsprechen Euklids Bedingung")
    func primitiveGenerators() {
        for m in 2...40 {
            for n in 1..<m {
                #expect(GaussInt(re: m, im: n).isPrimitiveGenerator == EuclidParameters(m: m, n: n).isPrimitiveCondition)
                #expect(GaussInt(re: m, im: n).legPair() == EuclidParameters(m: m, n: n).legPair())
            }
        }
        #expect(!GaussInt(re: 1, im: 2).isPrimitiveGenerator)
        #expect(!GaussInt(re: 2, im: 0).isPrimitiveGenerator)
    }
}

@Suite("Gauß-Seitenpaarsuche")
struct GaussianSidePairSearchTests {
    @Test("Probedivision zerlegt bekannte Werte")
    func trialFactors() {
        #expect(SegmentedFactorSieve.trialFactors(of: 1).isEmpty)
        #expect(SegmentedFactorSieve.trialFactors(of: 360) == [PrimePower(prime: 2, exponent: 3), PrimePower(prime: 3, exponent: 2), PrimePower(prime: 5, exponent: 1)])
        #expect(SegmentedFactorSieve.trialFactors(of: 97) == [PrimePower(prime: 97, exponent: 1)])
        #expect(SegmentedFactorSieve.primes(upTo: 30) == [2, 3, 5, 7, 11, 13, 17, 19, 23, 29])
    }

    @Test("Sieb stimmt mit Probedivision überein",
          arguments: [1...5_000, 999_000...1_001_000, (EulerCore.maximumEdge - 2_000)...EulerCore.maximumEdge])
    func sieveMatchesTrialDivision(range: ClosedRange<Edge>) {
        let primes = SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(range.upperBound))))
        let sieve = SegmentedFactorSieve(range: range, primes: primes)
        for value in range {
            #expect(Array(sieve.factors(of: value)) == SegmentedFactorSieve.trialFactors(of: value))
        }
    }

    @Test("Anzahl primitiver Partner jeder Größe ist 2^(ω−1)")
    func primitiveGeneratorCount() {
        for a in 1...200 {
            // Unabhängig: alle teilerfremden b mit a² + b² = □; b ≤ (a² − 1) / 2.
            var count = 0
            for b in 1...max(1, (a * a - 1) / 2) where gcd(a, b) == 1 {
                if perfectSquareRoot(SquareSum(a * a + b * b)) != nil { count += 1 }
            }
            let omega = SegmentedFactorSieve.trialFactors(of: a).count
            let expected = (a % 2 == 1 && a > 1) || a % 4 == 0 ? 1 << (omega - 1) : 0
            #expect(count == expected, "a = \(a)")
        }
    }

    @Test("Ziegel und Seitenpaare stimmen mit Euklid und Brute Force überein",
          arguments: [1...1_000, 44...500, 45...500, 240...240, 88...480])
    func matchesOtherAlgorithms(range: ClosedRange<Edge>) async throws {
        let euclid = try await searchAll(try BrickSearch.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .euclid))
        let brute = try await searchAll(try BrickSearch.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce))
        let configuration = try BrickSearch.Configuration(from: range.lowerBound, to: range.upperBound)
        for size in [1, 71, range.count] {
            var bricks: [Brick] = []
            var count = 0
            var lower = range.lowerBound
            while lower <= range.upperBound {
                let upper = min(lower + size - 1, range.upperBound)
                let result = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: lower...upper, hooks: RuntimeHooks())
                bricks += result.bricks
                count += result.sidePairCount ?? 0
                lower = upper + 1
            }
            #expect(bricks.sorted() == euclid.bricks)
            #expect(bricks.sorted() == brute.bricks)
            #expect(count == euclid.tripletCount)
        }
        let direct = try await searchAll(try BrickSearch.Configuration(from: range.lowerBound, to: range.upperBound, algorithm: .gaussian, mode: .direct, rangeSize: 71))
        #expect(direct.bricks == euclid.bricks)
        #expect(direct.tripletCount == euclid.tripletCount)
        if range == 1...1_000 { #expect(euclid.bricks.count == 5) }
        if range == 44...500 { #expect(euclid.bricks.contains(Brick(uncheckedA: 240, b: 117, c: 44))) }
    }

    @Test("Bereiche über der Blockgröße stimmen mit Euklid überein")
    func multipleBlocks() async throws {
        let range = 50_000...(50_000 + 2 * GaussianSidePairSearch.blockSize + 17)
        let configuration = try BrickSearch.Configuration(from: 1, to: range.upperBound)
        let primitives = try EuclidSidePairSearch.primitivePairs(maxEdge: range.upperBound, source: EuclidAllN.self)
        let euclid = try EuclidSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives, hooks: RuntimeHooks())
        let gauss = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: RuntimeHooks())
        #expect(gauss.bricks.sorted() == euclid.bricks.sorted())
        #expect(gauss.sidePairCount == euclid.sidePairCount)
        #expect(!gauss.bricks.isEmpty)
        let direct = try GaussianDirectSearch.scan(configuration: configuration, largestEdges: range, hooks: RuntimeHooks())
        #expect(direct.bricks.sorted() == gauss.bricks.sorted())
        #expect(direct.sidePairCount == gauss.sidePairCount)
    }

    @Test("Bereichsfunktion liefert dieselben Ziegel wie die direkte Suche")
    func preparedWorker() async throws {
        let configuration = try BrickSearch.Configuration(from: 1, to: 300)
        let worker = try GaussianSidePairSearch.prepare(configuration)
        let result = try await worker(1...300)
        let direct = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...300, hooks: RuntimeHooks())
        #expect(result.bricks.sorted() == direct.bricks.sorted())
        #expect(result.largestEdgeRange == 1...300)
    }
}

@Suite("Erzeuger je Fläche")
struct GaussianFaceGeneratorTests {
    /// Setzt `u · Π π^e` wieder zusammen.
    private func product(_ unit: GaussInt, _ factors: [GaussianPrimePower]) -> GaussInt {
        factors.reduce(unit) { value, power in
            (0..<power.exponent).reduce(value) { partial, _ in partial * power.prime }
        }
    }

    @Test("Bekannter Ziegel (240, 117, 44)")
    func knownBrick() throws {
        let generators = try #require(Brick(a: 240, b: 117, c: 44)).gaussianFaceGenerators
        #expect(generators.map(\.scale) == [3, 4, 1])
        #expect(generators.map(\.generator) == [GaussInt(re: 8, im: 5), GaussInt(re: 6, im: 5), GaussInt(re: 11, im: 2)])
        let last = generators[2]
        #expect(last.unit == GaussInt(re: -1, im: 0))
        #expect(last.primeFactors == [GaussianPrimePower(prime: GaussInt(re: 1, im: 2), exponent: 3)])
    }

    @Test("Ziegel bis 1000: Erzeuger und Zerlegung rekonstruieren jede Fläche")
    func bricksUpToThousand() throws {
        let configuration = try BrickSearch.Configuration(from: 1, to: 1_000)
        let bricks = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...1_000, hooks: RuntimeHooks()).bricks
        #expect(bricks.count == 5)
        for brick in bricks {
            for face in brick.gaussianFaceGenerators {
                #expect(face.generator.isPrimitiveGenerator)
                #expect(face.generator.legPair(scale: face.scale) == face.legs)
                #expect(face.unit.norm == 1)
                #expect(product(face.unit, face.primeFactors) == face.generator)
                for power in face.primeFactors {
                    let norm = Int(power.prime.norm)
                    #expect(norm % 4 == 1 && SegmentedFactorSieve.trialFactors(of: norm) == [PrimePower(prime: norm, exponent: 1)])
                }
            }
        }
    }

    @Test("Zerlegung rekonstruiert primitive Erzeuger und beliebige Zahlen")
    func factorizationReconstructs() {
        for m in 2...60 {
            for n in 1..<m {
                let w = GaussInt(re: m, im: n)
                let (unit, factors) = w.primeFactors()
                #expect(unit.norm == 1)
                #expect(product(unit, factors) == w)
                if w.isPrimitiveGenerator { #expect(factors.allSatisfy { $0.prime.norm % 4 == 1 }) }
            }
        }
        for value in [GaussInt(re: 2, im: 0), GaussInt(re: 3, im: 0), GaussInt(re: 0, im: 6), GaussInt(re: -7, im: 21)] {
            let (unit, factors) = value.primeFactors()
            #expect(product(unit, factors) == value)
        }
    }

    @Test("Exakte Division erkennt Reste")
    func exactDivision() {
        let w = GaussInt(re: 11, im: 2)
        #expect(w.dividedExactly(by: GaussInt(re: 1, im: 2)) == GaussInt(re: 3, im: -4))
        #expect(w.dividedExactly(by: GaussInt(re: 2, im: 1)) == nil)
        #expect(GaussInt(re: 5, im: 0).dividedExactly(by: GaussInt(re: 2, im: 1)) == GaussInt(re: 2, im: -1))
        #expect(GaussInt.generator(of: LegPair(high: 5, low: 3)) == nil)
    }
}

@Suite("Gauß-Varianten als Typen")
struct GaussianVariantTests {
    private static let variants: [BrickSearch.Options] = [[:], ["masks": "all"], ["factors": "trial"], ["masks": "all", "factors": "trial"]]

    /// In Debug-Builds prüft `forEachPartner` zusätzlich per `assert`, dass jeder
    /// Erzeuger primitiv ist und das Paar rekonstruiert.
    @Test("Beide Maskenregeln liefern dieselben Partner wie die unabhängige Aufzählung")
    func masksMatchEnumeration() {
        let squares = Set((0...4_000).map { $0 * $0 })
        for a in 1...2_000 {
            for minimum in [1, a / 3 + 1] {
                let expected = (minimum..<max(minimum, a)).filter { squares.contains(a * a + $0 * $0) }
                var half: [Int] = []
                var all: [Int] = []
                var workspace = GaussianSidePairSearch.PartnerWorkspace()
                let factors = SegmentedFactorSieve.trialFactors(of: a)
                GaussianSidePairSearch.forEachPartner(of: a, factors: factors, minimum: minimum, workspace: &workspace, masks: HalfMasks.self, hooks: NoHooks()) { half.append($0.value) }
                GaussianSidePairSearch.forEachPartner(of: a, factors: factors, minimum: minimum, workspace: &workspace, masks: AllMasks.self, hooks: NoHooks()) { all.append($0.value) }
                #expect(half.sorted() == expected, "a = \(a)")
                #expect(all.sorted() == expected, "a = \(a)")
            }
        }
    }

    @Test("Alle Varianten liefern in beiden Modi dieselben Ziegel und Tripel wie Euklid", arguments: variants)
    func variantsMatchEuclid(variant: BrickSearch.Options) async throws {
        let euclid = try await searchAll(try BrickSearch.Configuration(from: 1, to: 20_000, algorithm: .euclid))
        for mode in [BrickSearch.Mode.direct, .sidePairs] {
            let configuration = try BrickSearch.Configuration(from: 1, to: 20_000, algorithm: .gaussian, mode: mode, options: variant, workers: 3, rangeSize: 1_777)
            let gauss = try await searchAll(configuration)
            #expect(gauss.bricks == euclid.bricks)
            #expect(gauss.tripletCount == euclid.tripletCount)
        }
    }
}

@Suite("Filterstatistik der Gauß-Suche")
struct GaussianFilterStatisticsTests {
    /// Summiert Statistik, Tripel und Ziegel aller Batches.
    private func run(_ configuration: BrickSearch.Configuration, statistics: Bool = true)
        async throws -> (statistics: BrickSearch.FilterStatistics?, triplets: Int, bricks: [Brick]) {
        var total: BrickSearch.FilterStatistics?
        var triplets = 0
        var bricks: [Brick] = []
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true, filterStatistics: statistics)) {
            if let part = batch.filterStatistics { total = (total ?? .init()) + part }
            triplets += batch.tripletCount ?? 0
            bricks += batch.bricks
        }
        return (total, triplets, bricks.sorted())
    }

    @Test("Zählwerte sind konsistent, gleich in beiden Modi und ändern keine Ergebnisse",
          arguments: [[:], ["masks": "all"], ["factors": "trial"]] as [BrickSearch.Options])
    func consistent(variant: BrickSearch.Options) async throws {
        var reference: BrickSearch.FilterStatistics?
        for mode in [BrickSearch.Mode.direct, .sidePairs] {
            let configuration = try BrickSearch.Configuration(from: 1, to: 3_000, algorithm: .gaussian, mode: mode, options: variant, workers: 2, rangeSize: 700)
            let counted = try await run(configuration)
            let plain = try await run(configuration, statistics: false)
            let statistics = try #require(counted.statistics)
            #expect(plain.statistics == nil)
            #expect(counted.bricks == plain.bricks && counted.triplets == plain.triplets)
            // Jede Skalierung k | a wird genau einmal betrachtet; Kanten a ≡ 2 (mod 4) entfallen.
            #expect(statistics.scales == (1...3_000).filter { $0 % 4 != 2 }.reduce(0) { sum, a in sum + (1...a).filter { a % $0 == 0 }.count })
            #expect(statistics.primitiveSkippedEdges == 750)
            #expect(statistics.partners == counted.triplets + statistics.primitiveSkippedPairs && statistics.pairHits == counted.bricks.count)
            #expect(statistics.rejectedPartners == 0)
            #expect(statistics.masks >= statistics.rejectedMasks && statistics.unusableScales < statistics.scales)
            if let reference { #expect(statistics == reference) }
            reference = statistics
        }
    }

    @Test("Maskenregeln: all prüft doppelt so viele Masken und verwirft die Hälfte")
    func masks() async throws {
        let half = try #require(try await run(BrickSearch.Configuration(from: 1, to: 3_000, algorithm: .gaussian)).statistics)
        let all = try #require(try await run(BrickSearch.Configuration(from: 1, to: 3_000, algorithm: .gaussian, options: ["masks": "all"])).statistics)
        #expect(half.rejectedMasks == 0 && all.masks == 2 * half.masks && all.rejectedMasks == half.masks)
        #expect(all.partners == half.partners && all.largerPartners == half.largerPartners)
        #expect(all.pairChecks == half.pairChecks && all.pairHits == half.pairHits)
    }

    @Test("Untergrenze verwirft kleine Partner")
    func minimum() async throws {
        let statistics = try #require(try await run(BrickSearch.Configuration(from: 1_000, to: 3_000, algorithm: .gaussian)).statistics)
        #expect(statistics.rejectedPartners > 0 && statistics.largerPartners > 0)
    }
}

@Suite("Nur primitive Ziegel")
struct PrimitiveBrickTests {
    /// Gefundene Ziegel eines Suchwegs.
    private func bricks(_ path: BrickSearch.Path, minEdge: Edge, ranges: ClosedRange<Edge>) async throws -> [Brick] {
        let configuration = try BrickSearch.Configuration(from: minEdge, to: ranges.upperBound, algorithm: path.algorithm, mode: path.mode,
                                                         workers: 3, rangeSize: 7_777, selection: [ranges])
        return try await searchAll(configuration).bricks
    }

    @Test("Schnellpfade liefern dieselben primitiven Ziegel wie Euklid direct (volle Suche, gefiltert)",
          arguments: BrickSearch.Path.all.filter { $0.searchesPrimitiveBricks && $0.algorithm != .bruteForce },
          [(1, 1...60_000), (500, 500...80_000), (1, 30_001...90_000)] as [(Edge, ClosedRange<Edge>)])
    func fastPathMatchesFilteredSearch(path: BrickSearch.Path, bounds: (minEdge: Edge, ranges: ClosedRange<Edge>)) async throws {
        let reference = try #require(BrickSearch.Path.find(algorithm: .euclid, mode: .direct))
        let expected = try await bricks(reference, minEdge: bounds.minEdge, ranges: bounds.ranges)
        #expect(!expected.isEmpty && expected.allSatisfy(\.isPrimitive))
        #expect(try await bricks(path, minEdge: bounds.minEdge, ranges: bounds.ranges) == expected)
    }

    @Test("Alle Suchwege liefern nur primitive Ziegel; ihre Vielfachen ergeben alle Ziegel", arguments: BrickSearch.Path.all)
    func allPathsAgree(path: BrickSearch.Path) async throws {
        let all = try BruteForceDirectSearch.scan(from: 1, to: 3_000, filters: [])
        let primitive = try await bricks(path, minEdge: 1, ranges: 1...3_000)
        #expect(primitive == all.filter(\.isPrimitive))
        #expect(primitive.count == 10 && all.count == 39)
        #expect(primitive.flatMap { $0.multiples(upTo: 3_000) }.sorted() == all)
    }

    @Test("Vielfache eines Ziegels bis zur Obergrenze")
    func multiples() throws {
        let brick = try #require(Brick(a: 240, b: 117, c: 44))
        #expect(brick.multiples(upTo: 239).isEmpty)
        #expect(brick.multiples(upTo: 720).map(\.a) == [240, 480, 720])
        #expect(brick.multiples(upTo: 500).last == Brick(a: 480, b: 234, c: 88))
    }

    /// Aufsummierte Filterstatistik eines Laufs.
    private func statistics(_ path: BrickSearch.Path, to upper: Edge) async throws -> BrickSearch.FilterStatistics {
        let configuration = try BrickSearch.Configuration(from: 1, to: upper, algorithm: path.algorithm, mode: path.mode,
                                                         workers: 2, rangeSize: 1_111)
        var total = BrickSearch.FilterStatistics()
        for try await batch in EulerCore.batches(configuration, addOns: BrickSearch.AddOns(enabled: true, filterStatistics: true)) {
            total = total + (batch.filterStatistics ?? BrickSearch.FilterStatistics())
        }
        return total
    }

    @Test("Filterstatistik der Primitivsuche: Schnellpfade zählen gleich",
          arguments: BrickSearch.Path.all.filter { $0.searchesPrimitiveBricks && $0.algorithm != .bruteForce })
    func primitiveStatistics(path: BrickSearch.Path) async throws {
        let upper = 20_000
        let primitive = try await statistics(path, to: upper)
        // Bis 20.000: 29 primitive von 320 Ziegeln.
        #expect(primitive.pairHits == 29)
        #expect(primitive.pairChecks == 37_846 && primitive.primitiveSavedPairChecks == 35_179)
        #expect(primitive.nonPrimitiveHits == 140)
        #expect(primitive.primitiveSkippedPairs > 0)
        // Gauß überspringt jede Kante a ≡ 2 (mod 4), Euklid die Skalierungen.
        #expect(primitive.primitiveSkippedEdges == (path.algorithm == .gaussian ? upper / 4 : 0))
    }

    @Test("Brute Force side-pairs zählt die Seitenpaartabelle wie Gauß side-pairs")
    func bruteForceSidePairStatistics() async throws {
        let bruteForce = try await statistics(try #require(BrickSearch.Path.find(algorithm: .bruteForce, mode: .sidePairs)), to: 3_000)
        let gaussian = try await statistics(try #require(BrickSearch.Path.find(algorithm: .gaussian, mode: .sidePairs)), to: 3_000)
        #expect(bruteForce.pairHits == 10 && bruteForce.pairHits == gaussian.pairHits)
        #expect(bruteForce.pairChecks == gaussian.pairChecks && bruteForce.primitiveSavedPairChecks == gaussian.primitiveSavedPairChecks)
        #expect(bruteForce.nonPrimitiveHits == gaussian.nonPrimitiveHits)
        #expect(bruteForce.primitiveSkippedEdges == gaussian.primitiveSkippedEdges)
        #expect(bruteForce.primitiveSkippedPairs == gaussian.primitiveSkippedPairs)
    }

    @Test("Filter-Fallback zählt die verworfenen nicht-primitiven Ziegel")
    func fallbackStatistics() async throws {
        let path = try #require(BrickSearch.Path.find(algorithm: .bruteForce, mode: .direct))
        let statistics = try await statistics(path, to: 3_000)
        #expect(statistics.nonPrimitiveHits == 39 - 10)
        #expect(statistics.primitiveSkippedEdges + statistics.primitiveSkippedPairs == 0)
    }

    @Test("Schnellpfad bei allen SidePairs-Wegen und Gauß direct")
    func fastPaths() {
        #expect(BrickSearch.Path.all.filter(\.searchesPrimitiveBricks).map(\.id)
                == ["euclid/side-pairs", "brute-force/side-pairs", "gaussian/direct", "gaussian/side-pairs"])
    }
}

