//
//  Math
//

/// Gaußsche Zahl `re + im·i` mit ganzzahligen Teilen.
///
/// Jedes pythagoräische Kathetenpaar ist bis auf Einheit und Reihenfolge
/// `k · w²` mit einer Skalierung `k` und einem primitiven Erzeuger `w = m + n·i`.
/// `w²` entspricht Euklids Formel `(m² − n²) + 2mn·i`.
struct GaussInt: Hashable, Sendable {
    /// Realteil.
    let re: Int
    /// Imaginärteil.
    let im: Int

    /// Erstellt eine Gaußsche Zahl.
    /// - Parameters:
    ///   - re: Realteil.
    ///   - im: Imaginärteil.
    init(re: Int, im: Int) {
        self.re = re
        self.im = im
    }

    /// Produkt zweier Gaußscher Zahlen.
    /// - Parameters:
    ///   - lhs: Erster Faktor.
    ///   - rhs: Zweiter Faktor.
    /// - Returns: `(ac − bd) + (ad + bc)·i`.
    /// - Precondition: Die Berechnung läuft nicht über.
    static func * (lhs: GaussInt, rhs: GaussInt) -> GaussInt {
        GaussInt(re: lhs.re * rhs.re - lhs.im * rhs.im,
                 im: lhs.re * rhs.im + lhs.im * rhs.re)
    }

    /// Konjugierte Zahl `re − im·i`.
    var conjugate: GaussInt { GaussInt(re: re, im: -im) }

    /// Norm `re² + im²`; sie ist multiplikativ.
    /// - Precondition: Die Summe passt in `SquareSum`.
    var norm: SquareSum {
        let r = SquareSum(re.magnitude)
        let i = SquareSum(im.magnitude)
        return r * r + i * i
    }

    /// Quadrat der Zahl.
    /// - Returns: `(re² − im²) + 2·re·im·i`.
    /// - Precondition: Die Berechnung läuft nicht über.
    func squared() -> GaussInt { self * self }

    /// Gibt an, ob `w = m + n·i` ein primitives Kathetenpaar erzeugt.
    ///
    /// Bedingung wie bei Euklid: `m > n ≥ 1`, teilerfremd, unterschiedliche Parität.
    /// Dann ist `w` weder durch `1 + i` noch durch eine ganze Zahl größer 1 teilbar.
    var isPrimitiveGenerator: Bool {
        re > im && im >= 1 && ((re ^ im) & 1) == 1 && gcd(re, im) == 1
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
    private static func sumOfTwoSquares(_ p: Int) -> (Int, Int) {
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
