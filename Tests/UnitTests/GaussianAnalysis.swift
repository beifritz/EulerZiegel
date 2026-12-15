@testable import EulerZiegelCore

// Analysewerkzeug zu Gaußschen Zahlen: Zerlegung von Erzeugern und Herkunft der Ziegelflächen.
// Unabhängige Gegenprobe der Gauß-Suche; die Suche selbst braucht nur Produkt, Quadrat und
// `isPrimitiveGenerator` aus dem Core.

extension GaussInt {
    /// Konjugierte Zahl `re − im·i`.
    var conjugate: GaussInt { GaussInt(re: re, im: -im) }

    /// Norm `re² + im²`; sie ist multiplikativ.
    /// - Precondition: Die Summe passt in `SquareSum`.
    var norm: SquareSum {
        let r = SquareSum(re.magnitude)
        let i = SquareSum(im.magnitude)
        return r * r + i * i
    }

    /// Kathetenpaar aus `k · w²`.
    /// - Parameter scale: Positive Skalierung `k`.
    /// - Returns: Das Paar `k · |Re(w²)|`, `k · |Im(w²)|` in kanonischer Ordnung.
    /// - Precondition: Beide Teile von `w²` sind ungleich 0; die Berechnung läuft nicht über.
    func legPair(scale: Int = 1) -> LegPair {
        let square = squared()
        return LegPair(high: scale * abs(square.re), low: scale * abs(square.im))
    }

    /// Exakte Division in den Gaußschen Zahlen.
    /// - Parameter divisor: Teiler ungleich 0.
    /// - Returns: Quotient `self · conj(d) / N(d)`, oder `nil` bei Rest.
    func dividedExactly(by divisor: GaussInt) -> GaussInt? {
        let norm = Int(divisor.norm)
        precondition(norm > 0)
        let product = self * divisor.conjugate
        guard product.re % norm == 0 && product.im % norm == 0 else { return nil }
        return GaussInt(re: product.re / norm, im: product.im / norm)
    }

    /// Bestimmt Skalierung und primitiven Erzeuger eines Kathetenpaars ohne Suche.
    ///
    /// Mit `k = gcd(x, y)`, primitiver Hypotenuse `h'` und ungerader primitiver Kathete `o`
    /// gilt `m² = (h' + o) / 2` und `n² = (h' − o) / 2`.
    /// - Parameter pair: Kathetenpaar innerhalb der Kantengrenze.
    /// - Returns: `(k, w)` mit `k · w²` gleich dem Paar, oder `nil`, wenn das Paar nicht pythagoräisch ist.
    static func generator(of pair: LegPair) -> (scale: Int, generator: GaussInt)? {
        let x = pair.high.value
        let y = pair.low.value
        guard let hypotenuse = perfectSquareRoot(pair.high.square + pair.low.square) else { return nil }
        let scale = gcd(x, y)
        let odd = (x / scale) & 1 == 1 ? x / scale : y / scale
        let primitiveHypotenuse = hypotenuse / scale
        guard let m = perfectSquareRoot(SquareSum((primitiveHypotenuse + odd) / 2)),
              let n = perfectSquareRoot(SquareSum((primitiveHypotenuse - odd) / 2)) else { return nil }
        let generator = GaussInt(re: m, im: n)
        assert(generator.isPrimitiveGenerator && generator.legPair(scale: scale) == pair)
        return (scale, generator)
    }

    /// Zerlegung in Gaußsche Primzahlen.
    ///
    /// Über einem Primteiler `p ≡ 1 mod 4` der Norm liegen `x + y·i` und `y + x·i` mit
    /// `x² + y² = p`, `x > y > 0`; die Exponenten ergeben sich durch exakte Division.
    /// Über 2 liegt `1 + i`, eine Primzahl `p ≡ 3 mod 4` bleibt prim.
    /// - Returns: Einheit `u` und Primzahlpotenzen mit `self = u · Π π^e`.
    /// - Precondition: `self` ist ungleich 0.
    func primeFactors() -> (unit: GaussInt, factors: [GaussianPrimePower]) {
        precondition(norm > 0)
        var rest = self
        var factors: [GaussianPrimePower] = []
        func divideOut(_ prime: GaussInt) {
            var exponent = 0
            while let quotient = rest.dividedExactly(by: prime) {
                rest = quotient
                exponent += 1
            }
            if exponent > 0 { factors.append(GaussianPrimePower(prime: prime, exponent: exponent)) }
        }
        for power in SegmentedFactorSieve.trialFactors(of: Int(norm)) {
            let p = power.prime
            if p == 2 {
                divideOut(GaussInt(re: 1, im: 1))
            } else if p & 3 == 3 {
                divideOut(GaussInt(re: p, im: 0))
            } else {
                let (x, y) = Self.sumOfTwoSquares(p)
                divideOut(GaussInt(re: x, im: y))
                divideOut(GaussInt(re: y, im: x))
            }
        }
        assert(rest.norm == 1)
        return (rest, factors)
    }

    /// Darstellung einer Primzahl `p ≡ 1 mod 4` als `x² + y²` mit `x > y > 0`.
    fileprivate static func sumOfTwoSquares(_ p: Int) -> (Int, Int) {
        var y = 1
        while 2 * y * y < p {
            if let x = perfectSquareRoot(SquareSum(p - y * y)) { return (x, y) }
            y += 1
        }
        preconditionFailure("\(p) ist keine Summe zweier Quadrate")
    }
}

/// Potenz einer Gaußschen Primzahl in einer Zerlegung.
struct GaussianPrimePower: Hashable, Sendable {
    /// Gaußsche Primzahl im ersten Quadranten.
    let prime: GaussInt
    /// Positiver Exponent.
    let exponent: Int
}

/// Herkunft einer Ziegelfläche als `k · w²` mit Zerlegung des Erzeugers.
struct GaussianFaceGenerator: Hashable, Sendable {
    /// Kathetenpaar der Fläche.
    let legs: LegPair
    /// Skalierung `k = gcd` der beiden Kanten.
    let scale: Int
    /// Primitiver Erzeuger `w = m + n·i`.
    let generator: GaussInt
    /// Einheit `u` mit `w = u · Π π^e`.
    let unit: GaussInt
    /// Gaußsche Primzahlpotenzen des Erzeugers.
    let primeFactors: [GaussianPrimePower]

    /// Bestimmt Erzeuger und Zerlegung eines Kathetenpaars.
    /// - Parameter legs: Kathetenpaar innerhalb der Kantengrenze.
    /// - Returns: Herkunft der Fläche, oder `nil`, wenn das Paar nicht pythagoräisch ist.
    init?(legs: LegPair) {
        guard let (scale, generator) = GaussInt.generator(of: legs) else { return nil }
        let factorization = generator.primeFactors()
        self.legs = legs
        self.scale = scale
        self.generator = generator
        self.unit = factorization.unit
        self.primeFactors = factorization.factors
    }
}

extension Brick {
    /// Erzeuger der drei Flächen `(a, b)`, `(a, c)` und `(b, c)`.
    var gaussianFaceGenerators: [GaussianFaceGenerator] {
        let faces = [LegPair(high: a, low: b), LegPair(high: a, low: c), LegPair(high: b, low: c)]
        let generators = faces.compactMap(GaussianFaceGenerator.init(legs:))
        assert(generators.count == 3)
        return generators
    }
}
