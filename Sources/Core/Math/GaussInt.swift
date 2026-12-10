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
}
