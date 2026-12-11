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
        #expect(GaussianFactorSieve.trialFactors(of: 1).isEmpty)
        #expect(GaussianFactorSieve.trialFactors(of: 360) == [PrimePower(prime: 2, exponent: 3), PrimePower(prime: 3, exponent: 2), PrimePower(prime: 5, exponent: 1)])
        #expect(GaussianFactorSieve.trialFactors(of: 97) == [PrimePower(prime: 97, exponent: 1)])
        #expect(GaussianFactorSieve.primes(upTo: 30) == [2, 3, 5, 7, 11, 13, 17, 19, 23, 29])
    }

    @Test("Sieb stimmt mit Probedivision überein",
          arguments: [1...5_000, 999_000...1_001_000, (EulerCore.maximumEdge - 2_000)...EulerCore.maximumEdge])
    func sieveMatchesTrialDivision(range: ClosedRange<Edge>) {
        let primes = GaussianFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(range.upperBound))))
        let sieve = GaussianFactorSieve(range: range, primes: primes)
        for value in range {
            #expect(Array(sieve.factors(of: value)) == GaussianFactorSieve.trialFactors(of: value))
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
            let omega = GaussianFactorSieve.trialFactors(of: a).count
            let expected = (a % 2 == 1 && a > 1) || a % 4 == 0 ? 1 << (omega - 1) : 0
            #expect(count == expected, "a = \(a)")
        }
    }

    @Test("Partner stimmen mit unabhängiger Aufzählung überein, Erzeuger rekonstruieren das Paar")
    func partnersMatchEnumeration() {
        let squares = Set((0...4_000).map { $0 * $0 })
        for a in 1...2_000 {
            for minimum in [1, a / 3 + 1] {
                let partners = GaussianSidePairSearch.partners(of: a, minimum: minimum)
                let expected = (minimum..<max(minimum, a)).filter { squares.contains(a * a + $0 * $0) }
                #expect(partners.map(\.low.value).sorted() == expected)
                for partner in partners {
                    #expect(partner.generator.isPrimitiveGenerator)
                    #expect(partner.scale == gcd(a, partner.low.value))
                    #expect(partner.generator.legPair(scale: partner.scale) == LegPair(high: a, low: partner.low.value))
                }
            }
        }
    }

    @Test("Ziegel und Seitenpaare stimmen mit Euklid und Brute Force überein",
          arguments: [1...1_000, 44...500, 45...500, 240...240, 88...480])
    func matchesOtherStrategies(range: ClosedRange<Edge>) async throws {
        let euclid = try await searchAll(try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .euclid))
        let brute = try await searchAll(try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound, algorithm: .bruteForce))
        let configuration = try BrickSearchConfiguration(from: range.lowerBound, to: range.upperBound)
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
        if range == 1...1_000 { #expect(euclid.bricks.count == 10) }
        if range == 44...500 { #expect(euclid.bricks.contains(Brick(uncheckedA: 240, b: 117, c: 44))) }
    }

    @Test("Bereiche über der Blockgröße stimmen mit Euklid überein")
    func multipleBlocks() async throws {
        let range = 50_000...(50_000 + 2 * GaussianSidePairSearch.blockSize + 17)
        let configuration = try BrickSearchConfiguration(from: 1, to: range.upperBound)
        let primitives = try EuclidSidePairSearch.primitivePairs(maxEdge: range.upperBound)
        let euclid = try EuclidSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives)
        let gauss = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: RuntimeHooks())
        #expect(gauss.bricks.sorted() == euclid.bricks.sorted())
        #expect(gauss.sidePairCount == euclid.sidePairCount)
        #expect(!gauss.bricks.isEmpty)
    }

    @Test("Bereichsfunktion liefert dieselben Ziegel wie die direkte Suche")
    func preparedWorker() async throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 300)
        let worker = try GaussianSidePairSearch.prepare(configuration)
        let result = try await worker(1...300)
        let direct = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...300, hooks: RuntimeHooks())
        #expect(result.bricks.sorted() == direct.bricks.sorted())
        #expect(result.largestEdgeRange == 1...300)
    }
}

@Suite("Gauß-Add-ons über Hooks")
struct GaussianHookTests {
    /// Sammelt Fortschrittsmeldungen eines synchronen Suchlaufs.
    private final class Fractions { var values: [Double] = [] }

    @Test("Alle Hook-Varianten liefern dieselben Ziegel")
    func variantsMatch() throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 3_000)
        let range = 1...3_000
        let base = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: NoHooks())
        #expect(base.sidePairCount == nil)
        let counted = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: RuntimeHooks())
        #expect(counted.bricks.sorted() == base.bricks.sorted())
        for cancellation in [false, true] {
            for tripletCount in [false, true] {
                for capacity in [0, 4] {
                    let fractions = Fractions()
                    let hooks = RuntimeHooks(cancellation: cancellation, progress: { fractions.values.append($0) },
                                             tripletCount: tripletCount, sidePairCapacity: capacity)
                    let result = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
                    #expect(result.bricks.sorted() == base.bricks.sorted())
                    #expect(result.sidePairCount == (tripletCount ? counted.sidePairCount : nil))
                    #expect(fractions.values.last == 1)
                    #expect(fractions.values == fractions.values.sorted())
                }
            }
        }
    }

    @Test("Abbruch-Add-on beendet einen laufenden Bereich, ohne Add-on läuft er durch")
    func cancellationHook() async throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 2_000)
        let checked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...2_000,
                                                              hooks: RuntimeHooks(cancellation: true)).bricks.count
        }
        await #expect(throws: CancellationError.self) { try await checked.value }
        let unchecked = Task { () throws -> Int in
            withUnsafeCurrentTask { $0?.cancel() }
            return try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...2_000,
                                                              hooks: RuntimeHooks(cancellation: false)).bricks.count
        }
        #expect(try await unchecked.value > 0)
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
        let configuration = try BrickSearchConfiguration(from: 1, to: 1_000)
        let bricks = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...1_000, hooks: RuntimeHooks()).bricks
        #expect(bricks.count == 10)
        for brick in bricks {
            for face in brick.gaussianFaceGenerators {
                #expect(face.generator.isPrimitiveGenerator)
                #expect(face.generator.legPair(scale: face.scale) == face.legs)
                #expect(face.unit.norm == 1)
                #expect(product(face.unit, face.primeFactors) == face.generator)
                for power in face.primeFactors {
                    let norm = Int(power.prime.norm)
                    #expect(norm % 4 == 1 && GaussianFactorSieve.trialFactors(of: norm) == [PrimePower(prime: norm, exponent: 1)])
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
