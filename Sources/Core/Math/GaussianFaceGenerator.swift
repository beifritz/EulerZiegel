//
//  Math
//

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
