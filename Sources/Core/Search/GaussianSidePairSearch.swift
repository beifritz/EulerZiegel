/// Seitenpaarsuche über Gaußsche Zahlen, je größter Kante ohne Vorbereitung.
///
/// Zu jeder Kante `a` werden alle Partner `b < a` mit `a² + b² = □` aus den Teilern
/// von `a` bestimmt. Jedes Paar ist eindeutig `k · w²` mit Skalierung `k = gcd(a, b)`
/// und primitivem Erzeuger `w = m + n·i`. Die primitive Kathete `a / k` ist entweder
/// `Im(w²) = 2mn` (gerade) oder `Re(w²) = (m − n)(m + n)` (ungerade).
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

    /// Bestimmt alle kleineren Partner einer Kante.
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - minimum: Kleinster erlaubter Partner.
    /// - Returns: Partner `minimum ≤ b < a` ohne festgelegte Reihenfolge, jeder genau einmal.
    static func partners(of a: Edge, minimum: Edge) -> [Partner] {
        var result: [Partner] = []
        for scale in divisors(of: a) {
            let primitive = a / scale
            if primitive & 1 == 0 {
                // a / k = 2mn: Zerlegung von mn in n < m.
                let product = primitive / 2
                for n in divisors(of: product) where n * n < product {
                    append(GaussInt(re: product / n, im: n), scale: scale, legIsReal: false, a: a, minimum: minimum, to: &result)
                }
            } else {
                // a / k = (m − n)(m + n): Zerlegung in ungerade Faktoren s < t.
                for s in divisors(of: primitive) where s * s < primitive {
                    let t = primitive / s
                    append(GaussInt(re: (t + s) / 2, im: (t - s) / 2), scale: scale, legIsReal: true, a: a, minimum: minimum, to: &result)
                }
            }
        }
        return result
    }

    /// Übernimmt den Partner, wenn der Erzeuger primitiv ist und der Partner im Bereich liegt.
    private static func append(_ generator: GaussInt, scale: Int, legIsReal: Bool, a: Edge, minimum: Edge, to result: inout [Partner]) {
        guard generator.isPrimitiveGenerator else { return }
        let square = generator.squared()
        assert(scale * (legIsReal ? square.re : square.im) == a)
        let low = scale * (legIsReal ? square.im : square.re)
        guard low >= minimum && low < a else { return }
        result.append(Partner(low: Side(low), scale: scale, generator: generator))
    }

    /// Positive Teiler durch Probedivision.
    /// - Parameter value: Positiver Wert.
    /// - Returns: Alle positiven Teiler ohne festgelegte Reihenfolge.
    static func divisors(of value: Int) -> [Int] {
        var result: [Int] = []
        var d = 1
        while d <= value / d {
            if value % d == 0 {
                result.append(d)
                if d != value / d { result.append(value / d) }
            }
            d += 1
        }
        return result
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
        for a in largestEdges {
            let offset = a - largestEdges.lowerBound
            if offset & 255 == 0 {
                try Task.checkCancellation()
                progress?(Double(offset) / Double(largestEdges.count))
            }
            let high = Side(a)
            for partner in partners(of: a, minimum: minimum) {
                SidePairCollector.addPair(high: high, low: partner.low, firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks, capacity: sidePairCapacity)
            }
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
