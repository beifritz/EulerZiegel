// Ursprung: Experiment EulerZiegel-MN-Array, Stand ac80aa4.
// Integrierter Suchkern; öffentliche Aufrufe erfolgen über EulerCore.

/// Ziegel und Anzahl gültiger Seitenpaare einschließlich Skalierungen.
struct SearchResult: Sendable {
    let bricks: [Brick]
    let sidePairCount: Int
}

typealias SidePairs = [Int: [Int]]

/// Kanonisches primitives Kathetenpaar für die spätere Skalierung.
struct Pair: Sendable {
    let high: Int
    let low: Int
}

/// Notwendige obere m-Grenze, wenn beide Katheten höchstens maxEdge sind.
/// m² + n² ist die Hypotenuse; m⁴ ≤ 2 * maxEdge² ist deshalb notwendig.
/// - Parameter maxEdge: Positive Kante innerhalb EulerCore.maximumEdge.
/// - Returns: Exakt abgerundete vierte Wurzel von 2 * maxEdge².
func primitiveMaxM(maxEdge: Int) -> Int {
    integerSquareRoot(integerSquareRoot(2 * maxEdge * maxEdge))
}

/// Sammelt primitive Kathetenpaare über den gemeinsamen Tripelgenerator.
/// - Parameter maxEdge: Größte erlaubte Kathete.
/// - Returns: Primitive Paare ohne Skalierungen; beide Katheten liegen innerhalb der Grenze.
/// - Throws: CancellationError bei Task-Abbruch während der Parametersuche.
func primitivePairs(maxEdge: Int) throws -> [Pair] {
    let maxM = primitiveMaxM(maxEdge: maxEdge)
    var pairs: [Pair] = []
    // Die Messversion reservierte maxEdge / 5; die Kappe begrenzt Vorabbelegung.
    pairs.reserveCapacity(min(maxEdge / 5, 1_000_000))
    guard maxM >= 2 else { return pairs }
    var generator = EuclidTripletGenerator(mStart: 2, mEnd: maxM)
    while let triplet = try generator.next(checkCancellation: { try Task.checkCancellation() }) {
        if triplet.high <= maxEdge {
            pairs.append(Pair(high: triplet.high, low: triplet.low))
        }
    }
    return pairs
}

func sidePairs(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Int>, primitives: [Pair]) throws -> SidePairs {
    var result: SidePairs = [:]
    let minimum = configuration.edges.lowerBound
    switch configuration.algorithm {
    case .euclid:
        for (index, pair) in primitives.enumerated() {
            if index & 255 == 0 { try Task.checkCancellation() }
            let first = (largestEdges.lowerBound - 1) / pair.high + 1
            let last = largestEdges.upperBound / pair.high
            guard first <= last else { continue }
            for scale in first...last {
                if scale & 255 == 0 { try Task.checkCancellation() }
                let low = pair.low * scale
                guard low >= minimum else { continue }
                let high = pair.high * scale
                // Bei gültigen MN-Paaren redundant; dieselben Filter sind bewusst wählbar.
                guard configuration.filters.allowsParity(high, low) else { continue }
                if configuration.filters.contains(.residues),
                   !configuration.filters.allowsSquareCandidate(high * high + low * low) { continue }
                result[high, default: []].append(low)
            }
        }
    case .bruteForce:
        for a in largestEdges {
            try Task.checkCancellation()
            guard minimum < a else { continue }
            let square = a * a
            for b in minimum..<a {
                if b & 255 == 0 { try Task.checkCancellation() }
                guard configuration.filters.allowsParity(a, b) else { continue }
                let sum = square + b * b
                guard configuration.filters.allowsSquareCandidate(sum) else { continue }
                if isSquare(sum) { result[a, default: []].append(b) }
            }
        }
    }
    return result
}

func scanC(_ pairs: SidePairs) throws -> [Brick] {
    var bricks: [Brick] = []
    for (a, partners) in pairs {
        try Task.checkCancellation()
        let sides = partners.sorted(by: >)
        guard sides.count >= 2 else { continue }
        for i in 0..<(sides.count - 1) {
            if i & 255 == 0 { try Task.checkCancellation() }
            let b = sides[i]
            for j in (i + 1)..<sides.count {
                if j & 255 == 0 { try Task.checkCancellation() }
                let c = sides[j]
                if isSquare(b * b + c * c) { bricks.append(Brick(a: a, b: b, c: c)) }
            }
        }
    }
    return bricks.sorted()
}

private func prepare(_ configuration: BrickSearchConfiguration) throws -> [Pair] {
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
func searchWithCounts(_ configuration: BrickSearchConfiguration) async throws -> SearchResult {
    let primitives = try prepare(configuration)
    return try searchRange(configuration, range: configuration.edges, primitives: primitives)
}

private func searchRange(_ configuration: BrickSearchConfiguration, range: ClosedRange<Int>, primitives: [Pair]) throws -> SearchResult {
    let pairs = try sidePairs(configuration: configuration, largestEdges: range, primitives: primitives)
    var count = 0
    for partners in pairs.values {
        try Task.checkCancellation()
        count += partners.count
    }
    return try SearchResult(bricks: scanC(pairs), sidePairCount: count)
}

/// Erstellt eine nachfragegesteuerte Folge; die Bereichsreihenfolge ist nicht garantiert.
func searchRanges(_ configuration: BrickSearchConfiguration, parallel: BrickScanParallelConfiguration) -> RangeResults {
    RangeResults(edges: configuration.edges, parallel: parallel) {
        let primitives = try prepare(configuration)
        return { range in
            let result = try searchRange(configuration, range: range, primitives: primitives)
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}

/// Sammelt Ergebnisse und Counts disjunkter Bereiche.
/// - Parameters:
///   - configuration: Globaler Suchbereich und Verfahren.
///   - parallel: Bereichsgröße und maximale Workerzahl.
/// - Returns: Sortierte Ziegel und Seitenpaaranzahl einschließlich Skalierungen.
/// - Throws: CancellationError bei Task-Abbruch.
func searchParallelWithCounts(_ configuration: BrickSearchConfiguration, parallel: BrickScanParallelConfiguration) async throws -> SearchResult {
    var bricks: [Brick] = []
    var count = 0
    for try await result in searchRanges(configuration, parallel: parallel) {
        bricks.append(contentsOf: result.bricks)
        count += result.sidePairCount
    }
    try Task.checkCancellation()
    return SearchResult(bricks: bricks.sorted(), sidePairCount: count)
}
