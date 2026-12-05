// Ursprung: Experiment EulerZiegel-MN-Array, Stand ac80aa4.
// Integrierter Suchkern; öffentliche Aufrufe erfolgen über EulerCore.

typealias SidePairs = [Side: [Side]]

/// Notwendige obere m-Grenze, wenn beide Katheten höchstens maxEdge sind.
/// m² + n² ist die Hypotenuse; m⁴ ≤ 2 * maxEdge² ist deshalb notwendig.
/// - Parameter maxEdge: Positive Kante innerhalb EulerCore.maximumEdge.
/// - Returns: Exakt abgerundete vierte Wurzel von 2 * maxEdge².
func primitiveMaxM(maxEdge: Edge) -> Int {
    Int(integerSquareRoot(integerSquareRoot(2 * SquareSum(maxEdge) * SquareSum(maxEdge))))
}

/// Sammelt primitive Kathetenpaare über den gemeinsamen Tripelgenerator.
/// - Parameter maxEdge: Größte erlaubte Kathete.
/// - Returns: Primitive Paare ohne Skalierungen; beide Katheten liegen innerhalb der Grenze.
/// - Throws: CancellationError bei Task-Abbruch während der Parametersuche.
func primitivePairs(maxEdge: Edge) throws -> [LegPair] {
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

/// Sucht mit Seitenpaaren in einem Bereich größter Kanten.
/// - Parameters:
///   - configuration: Globale Suchgrenzen und gewähltes Verfahren.
///   - largestEdges: Bereich der größten Kante.
///   - primitives: Für Euklid vorbereitete primitive Paare.
///   - progress: Optionaler Arbeitsstand des Bereichs.
/// - Returns: Erzeugte Seitenpaare und sortierte Ziegel.
/// - Throws: CancellationError bei Task-Abbruch.
func searchSidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], progress: ((Double) -> Void)? = nil) throws -> (pairs: SidePairs, bricks: [Brick]) {
    var pairs: SidePairs = [:]
    var bricks: [Brick] = []
    switch configuration.algorithm {
    case .euclid:
        try scalePairs(configuration: configuration, largestEdges: largestEdges, primitives: primitives,
                       pairs: &pairs, bricks: &bricks, progress: progress)
    case .bruteForce:
        try findPairs(configuration: configuration, largestEdges: largestEdges,
                      pairs: &pairs, bricks: &bricks, progress: progress)
    }
    progress?(1)
    return (pairs, bricks.sorted())
}

/// Skaliert primitive Kathetenpaare in den Bereich der größten Kante.
private func scalePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], pairs: inout SidePairs, bricks: inout [Brick], progress: ((Double) -> Void)?) throws {
    let minimum = configuration.edges.lowerBound
    let checkResidues = configuration.filters.contains(.residues)
    for (index, pair) in primitives.enumerated() {
        if index & 255 == 0 {
            try Task.checkCancellation()
            progress?(Double(index) / Double(primitives.count))
        }
        let first = (largestEdges.lowerBound - 1) / pair.high.value + 1
        let last = largestEdges.upperBound / pair.high.value
        guard first <= last else { continue }
        for scale in first...last {
            let low = pair.low.value * scale
            guard low >= minimum else { continue }
            let high = pair.high.value * scale
            // Bei gültigen MN-Paaren redundant; dieselben Filter sind bewusst wählbar.
            guard configuration.filters.allowsParity(high, low) else { continue }
            if checkResidues,
               !configuration.filters.allowsSquareCandidate(pair.sumOfSquares) { continue }
            addPair(high: Side(high), low: Side(low), pairs: &pairs, bricks: &bricks)
        }
    }
}

/// Findet Seitenpaare durch direkte Prüfung ihrer Flächendiagonale.
private func findPairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, pairs: inout SidePairs, bricks: inout [Brick], progress: ((Double) -> Void)?) throws {
    let minimum = configuration.edges.lowerBound
    for a in largestEdges {
        try Task.checkCancellation()
        if (a - largestEdges.lowerBound) & 255 == 0 {
            progress?(Double(a - largestEdges.lowerBound) / Double(largestEdges.count))
        }
        guard minimum < a else { continue }
        let high = Side(a)
        let square = high.square
        for b in minimum..<a {
            guard configuration.filters.allowsParity(a, b) else { continue }
            let low = Side(b)
            let sum = square + low.square
            guard configuration.filters.allowsSquareCandidate(sum) else { continue }
            if integralDiagonal(squareSum: sum) != nil {
                addPair(high: high, low: low, pairs: &pairs, bricks: &bricks)
            }
        }
    }
}

/// Ergänzt ein Seitenpaar und prüft es mit allen bisherigen Partnern auf Ziegel.
private func addPair(high: Side, low: Side, pairs: inout SidePairs, bricks: inout [Brick]) {
    for partner in pairs[high, default: []] {
        if low.diagonal(to: partner) != nil {
            bricks.append(Brick(a: high.value, b: low.value, c: partner.value))
        }
    }
    pairs[high, default: []].append(low)
}

private func prepare(_ configuration: BrickSearchConfiguration) throws -> [LegPair] {
    try Task.checkCancellation()
    switch configuration.algorithm {
    case .euclid: return try primitivePairs(maxEdge: configuration.edges.upperBound)
    case .bruteForce: return []
    }
}

private func searchRange(_ configuration: BrickSearchConfiguration, range: ClosedRange<Edge>, primitives: [LegPair], progress: BrickSearchProgress? = nil) throws -> RangeResult {
    let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives,
                                     progress: { progress?.update(range: range, fraction: $0) })
    var count = 0
    for partners in result.pairs.values {
        try Task.checkCancellation()
        count += partners.count
    }
    return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: count)
}

/// Bereitet die Seitenpaarsuche einmal für alle Bereiche vor.
func prepareSidePairSearch(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil) throws -> RangeWorker {
    let primitives = try prepare(configuration)
    return { range in
        try searchRange(configuration, range: range, primitives: primitives, progress: progress)
    }
}
