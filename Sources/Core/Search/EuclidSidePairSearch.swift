/// Seitenpaarsuche durch Skalieren primitiver Euklid-Paare.
enum EuclidSidePairSearch {
    /// Notwendige obere m-Grenze, wenn beide Katheten höchstens maxEdge sind.
    /// m² + n² ist die Hypotenuse; m⁴ ≤ 2 * maxEdge² ist deshalb notwendig.
    /// - Parameter maxEdge: Positive Kante innerhalb EulerCore.maximumEdge.
    /// - Returns: Exakt abgerundete vierte Wurzel von 2 * maxEdge².
    static func primitiveMaxM(maxEdge: Edge) -> Int {
        Int(integerSquareRoot(integerSquareRoot(2 * SquareSum(maxEdge) * SquareSum(maxEdge))))
    }

    /// Sammelt primitive Kathetenpaare über den gemeinsamen Tripelgenerator.
    /// - Parameter maxEdge: Größte erlaubte Kathete.
    /// - Returns: Primitive Paare ohne Skalierungen; beide Katheten liegen innerhalb der Grenze.
    /// - Throws: CancellationError bei Task-Abbruch während der Parametersuche.
    static func primitivePairs(maxEdge: Edge) throws -> [LegPair] {
        let maxM = primitiveMaxM(maxEdge: maxEdge)
        var pairs: [LegPair] = []
        // Die Messversion reservierte maxEdge / 5; die Kappe begrenzt Vorabbelegung.
        pairs.reserveCapacity(min(maxEdge / 5, 1_000_000))
        guard maxM >= 2 else { return pairs }
        var generator = EuclidLegPairGenerator(mStart: 2, mEnd: maxM)
        while let pair = try generator.next(checkCancellation: { try Task.checkCancellation() }) {
            if pair.high.value <= maxEdge {
                pairs.append(pair)
            }
        }
        return pairs
    }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - primitives: Einmalig vorbereitete primitive Kathetenpaare.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands im Bereich.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    /// - Returns: Anzahl der Seitenpaare und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch.
    static func searchSidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], progress: ((Double) -> Void)? = nil, countTriplets: Bool = true) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
        var bricks: [Brick] = []
        try scalePairs(configuration: configuration, largestEdges: largestEdges, primitives: primitives,
                       pairs: &pairs, bricks: &bricks, progress: progress)
        return try SidePairCollector.finish(pairs: pairs, bricks: bricks, progress: progress, countTriplets: countTriplets)
    }

    /// Skaliert primitive Kathetenpaare in den Bereich der größten Kante.
    private static func scalePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], pairs: inout SidePairCollector.SidePairs, bricks: inout [Brick], progress: ((Double) -> Void)?) throws {
        let minimum = configuration.edges.lowerBound
        for (index, pair) in primitives.enumerated() {
            if index & 1023 == 0 { try Task.checkCancellation() }
            if index & 255 == 0 {
                progress?(Double(index) / Double(primitives.count))
            }
            // Oberhalb des Bereichs gibt es keinen positiven Skalierungsfaktor.
            guard pair.high.value <= largestEdges.upperBound else { continue }
            let first = (largestEdges.lowerBound - 1) / pair.high.value + 1
            let last = largestEdges.upperBound / pair.high.value
            guard first <= last else { continue }
            for scale in first...last {
                let low = pair.low.value * scale
                guard low >= minimum else { continue }
                let high = pair.high.value * scale
                SidePairCollector.addPair(high: Side(high), low: Side(low), firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks)
            }
        }
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - progress: Optionaler gemeinsam genutzter Fortschritt.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    /// - Returns: Bereichsfunktion mit vorbereiteten primitiven Paaren.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil, countTriplets: Bool = true) throws -> RangeWorker {
        try Task.checkCancellation()
        let primitives = try primitivePairs(maxEdge: configuration.edges.upperBound)
        return { range in
            let report: ((Double) -> Void)? = progress.map { progress in
                { progress.update(range: range, fraction: $0) }
            }
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives,
                                             progress: report, countTriplets: countTriplets)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}
