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
    @Test("Teiler durch Probedivision")
    func divisors() {
        #expect(GaussianSidePairSearch.divisors(of: 1) == [1])
        #expect(GaussianSidePairSearch.divisors(of: 36).sorted() == [1, 2, 3, 4, 6, 9, 12, 18, 36])
        #expect(GaussianSidePairSearch.divisors(of: 13).sorted() == [1, 13])
    }

    @Test("Partner stimmen mit unabhängiger Aufzählung überein, Erzeuger rekonstruieren das Paar")
    func partnersMatchEnumeration() {
        let squares = Set((0...1_000).map { $0 * $0 })
        for a in 1...500 {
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
                let result = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: lower...upper)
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

    @Test("Bereichsfunktion liefert dieselben Ziegel wie die direkte Suche")
    func preparedWorker() async throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 300)
        let worker = try GaussianSidePairSearch.prepare(configuration)
        let result = try await worker(1...300)
        let direct = try GaussianSidePairSearch.searchSidePairs(configuration: configuration, largestEdges: 1...300)
        #expect(result.bricks.sorted() == direct.bricks.sorted())
        #expect(result.largestEdgeRange == 1...300)
    }
}
