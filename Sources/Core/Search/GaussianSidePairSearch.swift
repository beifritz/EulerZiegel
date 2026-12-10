/// Seitenpaarsuche über Gaußsche Zahlen, je größter Kante ohne Vorbereitung.
///
/// Zu jeder Kante `a` werden alle Partner `b < a` mit `a² + b² = □` aus der
/// Primfaktorzerlegung von `a` bestimmt. Jedes Paar ist eindeutig `k · w²` mit
/// Skalierung `k = gcd(a, b)` und primitivem Erzeuger `w = m + n·i`. Die primitive
/// Kathete `a' = a / k` ist entweder `Re(w²) = (m − n)(m + n)` (ungerade) oder
/// `Im(w²) = 2mn` (durch 4 teilbar). Weil `m` und `n` teilerfremd sind, geht jede
/// Primzahlpotenz ganz an einen Faktor (unitäre Zerlegung); so entstehen genau
/// `2^(ω(a') − 1)` Erzeuger ohne Probieren.
enum GaussianSidePairSearch {
    /// Partner einer Kante mit Herkunft aus Gaußschen Zahlen.
    struct Partner: Hashable, Sendable {
        /// Kleinere Kathete `b`.
        let low: Side
        /// Skalierung `k = gcd(a, b)`.
        let scale: Int
        /// Primitiver Erzeuger `w = m + n·i`.
        let generator: GaussInt
    }

    /// Kanten je Siebblock; begrenzt den Speicher unabhängig von der Bereichsgröße.
    static let blockSize = 65_536

    /// Bestimmt alle kleineren Partner einer Kante per Probedivision (Referenz).
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - minimum: Kleinster erlaubter Partner.
    /// - Returns: Partner `minimum ≤ b < a` ohne festgelegte Reihenfolge, jeder genau einmal.
    static func partners(of a: Edge, minimum: Edge) -> [Partner] {
        partners(of: a, factors: FactorSieve.trialFactors(of: a), minimum: minimum)
    }

    /// Bestimmt alle kleineren Partner einer Kante aus ihrer Primfaktorzerlegung.
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - factors: Vollständige Primfaktorzerlegung von `a`.
    ///   - minimum: Kleinster erlaubter Partner.
    /// - Returns: Partner `minimum ≤ b < a` ohne festgelegte Reihenfolge, jeder genau einmal.
    static func partners(of a: Edge, factors: some Collection<PrimePower>, minimum: Edge) -> [Partner] {
        let powers = Array(factors)
        var result: [Partner] = []
        // Zähler über alle Exponentenvektoren f ≤ e; k = Π p^f durchläuft alle Teiler von a.
        var used = [Int](repeating: 0, count: powers.count)
        while true {
            var scale = 1
            var rest: [PrimePower] = []
            for (index, power) in powers.enumerated() {
                for _ in 0..<used[index] { scale *= power.prime }
                let remaining = power.exponent - used[index]
                if remaining > 0 { rest.append(PrimePower(prime: power.prime, exponent: remaining)) }
            }
            appendGenerators(a: a, scale: scale, primitive: rest, minimum: minimum, to: &result)

            var index = 0
            while index < powers.count && used[index] == powers[index].exponent {
                used[index] = 0
                index += 1
            }
            guard index < powers.count else { break }
            used[index] += 1
        }
        return result
    }

    /// Erzeugt alle primitiven Erzeuger zur primitiven Kathete `a / scale`.
    private static func appendGenerators(a: Edge, scale: Int, primitive: [PrimePower], minimum: Edge, to result: inout [Partner]) {
        let legIsReal: Bool
        var parts = primitive
        if let first = parts.first, first.prime == 2 {
            // Gerade: a' = 2mn erfordert 4 | a'; zerlegt wird mn = a' / 2.
            guard first.exponent >= 2 else { return }
            parts[0] = PrimePower(prime: 2, exponent: first.exponent - 1)
            legIsReal = false
        } else {
            // Ungerade: a' = (m − n)(m + n) erfordert a' > 1.
            guard !parts.isEmpty else { return }
            legIsReal = true
        }
        let values = parts.map { power in (0..<power.exponent).reduce(1) { value, _ in value * power.prime } }
        let product = values.reduce(1, *)
        for mask in 0..<(1 << values.count) {
            var smaller = 1
            for (index, value) in values.enumerated() where mask & (1 << index) != 0 { smaller *= value }
            let larger = product / smaller
            guard smaller < larger else { continue }
            let generator = legIsReal
                ? GaussInt(re: (larger + smaller) / 2, im: (larger - smaller) / 2)
                : GaussInt(re: larger, im: smaller)
            append(generator, scale: scale, legIsReal: legIsReal, a: a, minimum: minimum, to: &result)
        }
    }

    /// Übernimmt den Partner, wenn er im erlaubten Bereich liegt.
    private static func append(_ generator: GaussInt, scale: Int, legIsReal: Bool, a: Edge, minimum: Edge, to result: inout [Partner]) {
        assert(generator.isPrimitiveGenerator)
        let square = generator.squared()
        assert(scale * (legIsReal ? square.re : square.im) == a)
        let low = scale * (legIsReal ? square.im : square.re)
        guard low >= minimum && low < a else { return }
        result.append(Partner(low: Side(low), scale: scale, generator: generator))
    }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands im Bereich.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    ///   - sidePairCapacity: Reservierte Plätze pro belegter Seitenpaarzeile.
    /// - Returns: Anzahl der Seitenpaare und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func searchSidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, progress: ((Double) -> Void)? = nil, countTriplets: Bool = true, sidePairCapacity: Int = 0) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
        var bricks: [Brick] = []
        let minimum = configuration.edges.lowerBound
        let primes = FactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound))))
        var blockStart = largestEdges.lowerBound
        while blockStart <= largestEdges.upperBound {
            let blockEnd = blockStart + min(blockSize - 1, largestEdges.upperBound - blockStart)
            let sieve = FactorSieve(range: blockStart...blockEnd, primes: primes)
            for a in blockStart...blockEnd {
                let offset = a - largestEdges.lowerBound
                if offset & 255 == 0 {
                    try Task.checkCancellation()
                    progress?(Double(offset) / Double(largestEdges.count))
                }
                let high = Side(a)
                for partner in partners(of: a, factors: sieve.factors(of: a), minimum: minimum) {
                    SidePairCollector.addPair(high: high, low: partner.low, firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks, capacity: sidePairCapacity)
                }
            }
            blockStart = blockEnd + 1
        }
        return try SidePairCollector.finish(pairs: pairs, bricks: bricks, progress: progress, countTriplets: countTriplets)
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    ///   - sidePairCapacity: Reservierte Plätze pro belegter Seitenpaarzeile.
    /// - Returns: Bereichsfunktion ohne globale Vorberechnung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil, countTriplets: Bool = true, sidePairCapacity: Int = 0) throws -> RangeWorker {
        try Task.checkCancellation()
        return { range in
            let report: ((Double) -> Void)? = progress.map { progress in
                { progress.update(range: range, fraction: $0) }
            }
            let result = try searchSidePairs(configuration: configuration, largestEdges: range,
                                             progress: report, countTriplets: countTriplets, sidePairCapacity: sidePairCapacity)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}
