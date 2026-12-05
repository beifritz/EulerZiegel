// Ursprung: Experiment EulerZiegel-MN-Array, Stand ac80aa4.
// Integrierter Suchkern; öffentliche Aufrufe erfolgen über EulerCore.

typealias SidePairs = [Edge: [Edge]]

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
        if pair.high <= maxEdge {
            pairs.append(pair)
        }
    }
    return pairs
}

func sidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], progress: ((Double) -> Void)? = nil) throws -> SidePairs {
    var result: SidePairs = [:]
    let minimum = configuration.edges.lowerBound
    switch configuration.algorithm {
    case .euclid:
        for (index, pair) in primitives.enumerated() {
            if index & 255 == 0 {
                try Task.checkCancellation()
                progress?(Double(index) / Double(primitives.count))
            }
            let first = (largestEdges.lowerBound - 1) / pair.high + 1
            let last = largestEdges.upperBound / pair.high
            guard first <= last else { continue }
            for scale in first...last {
                let low = pair.low * scale
                guard low >= minimum else { continue }
                let high = pair.high * scale
                // Bei gültigen MN-Paaren redundant; dieselben Filter sind bewusst wählbar.
                guard configuration.filters.allowsParity(high, low) else { continue }
                if configuration.filters.contains(.residues),
				   !configuration.filters.allowsSquareCandidate(pair.sumOfSquares) { continue }
                result[high, default: []].append(low)
            }
        }
    case .bruteForce:
        for a in largestEdges {
            try Task.checkCancellation()
            if (a - largestEdges.lowerBound) & 255 == 0 {
                progress?(Double(a - largestEdges.lowerBound) / Double(largestEdges.count))
            }
            guard minimum < a else { continue }
            let square = SquareSum(a) * SquareSum(a)
            for b in minimum..<a {
                guard configuration.filters.allowsParity(a, b) else { continue }
                let sum = square + SquareSum(b) * SquareSum(b)
                guard configuration.filters.allowsSquareCandidate(sum) else { continue }
                if integralDiagonal(squareSum: sum) != nil { result[a, default: []].append(b) }
            }
        }
    }
    progress?(1)
    return result
}

func scanC(_ pairs: SidePairs, progress: ((Double) -> Void)? = nil) throws -> [Brick] {
    var bricks: [Brick] = []
    for (index, entry) in pairs.enumerated() {
        let (a, partners) = entry
        try Task.checkCancellation()
        if index & 255 == 0 { progress?(Double(index) / Double(pairs.count)) }

        // Jedes Paar von Positionen wird einmal geprüft; die Reihenfolge ist unerheblich.
		guard partners.count >= 2 else { continue }
		for i in 0..<(partners.count - 1) {
			let b = partners[i]
			for j in (i + 1)..<partners.count {
				let c = partners[j]
				if diagonal(b, c) != nil {
					bricks.append(Brick(a: a, b: b, c: c))
				}
			}
		}
    }
    progress?(1)
    return bricks.sorted()
}

private func prepare(_ configuration: BrickSearchConfiguration) throws -> [LegPair] {
    try Task.checkCancellation()
    switch configuration.algorithm {
    case .euclid: return try primitivePairs(maxEdge: configuration.edges.upperBound)
    case .bruteForce: return []
    }
}

/// Sucht seriell und zählt Seitenpaare aus derselben Seitentabelle.
/// - Parameter configuration: Globaler Suchbereich und Verfahren.
/// - Returns: Sortierte Ziegel und Anzahl der Paare mit beiden Katheten im Bereich.
/// - Throws: CancellationError bei Task-Abbruch.
func searchWithCounts(_ configuration: BrickSearchConfiguration) async throws -> RangeResult {
    let primitives = try prepare(configuration)
    return try searchRange(configuration, range: configuration.edges, primitives: primitives)
}

private func searchRange(_ configuration: BrickSearchConfiguration, range: ClosedRange<Edge>, primitives: [LegPair], progress: BrickSearchProgress? = nil) throws -> RangeResult {
    let pairs = try sidePairs(configuration: configuration, largestEdges: range, primitives: primitives,
                              progress: { progress?.update(range: range, pairs: true, fraction: $0) })
    var count = 0
    for partners in pairs.values {
        try Task.checkCancellation()
        count += partners.count
    }
    return try RangeResult(largestEdgeRange: range, bricks: scanC(pairs, progress: { progress?.update(range: range, pairs: false, fraction: $0) }), sidePairCount: count)
}

/// Erstellt eine nachfragegesteuerte Folge; die Bereichsreihenfolge ist nicht garantiert.
func sidePairRanges(_ configuration: BrickSearchConfiguration, parallel: RangeConfiguration, progress: BrickSearchProgress? = nil) -> RangeResults {
    RangeResults(edges: configuration.edges, parallel: parallel) {
        let primitives = try prepare(configuration)
        return { range in
            try searchRange(configuration, range: range, primitives: primitives, progress: progress)
        }
    }
}
