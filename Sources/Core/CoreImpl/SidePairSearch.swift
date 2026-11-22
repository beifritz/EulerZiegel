// Ursprung: Experiment EulerZiegel-MN-Array, Stand ac80aa4.
// Integrierter Suchkern; öffentliche Aufrufe erfolgen über EulerCore.

/// Ziegel und Anzahl gültiger Seitenpaare einschließlich Skalierungen.
struct SearchResult: Sendable {
    let bricks: [Brick]
    let sidePairCount: Int
}

typealias SidePairs = [Int: [Int]]

/// Ganzzahlige Wurzel; korrigiert die Gleitkommaschätzung ohne Überlauf.
func integerSquareRoot(_ value: Int) -> Int {
    precondition(value >= 0)
    if value < 2 { return value }
    var root = Int(Double(value).squareRoot())
    while root > value / root { root -= 1 }
    while root + 1 <= value / (root + 1) { root += 1 }
    return root
}

func isPerfectSquare(_ value: Int) -> Bool {
    guard value >= 0 else { return false }
    let root = integerSquareRoot(value)
    return root * root == value
}

struct Pair: Sendable {
    let high: Int
    let low: Int
}

// m² + n² ist die Hypotenuse und höchstens sqrt(2) * maxEdge.
// m⁴ <= 2 * maxEdge² ist notwendig; beide Wurzeln werden exakt korrigiert.
func primitiveMaxM(maxEdge: Int) -> Int {
    integerSquareRoot(integerSquareRoot(2 * maxEdge * maxEdge))
}

func primitivePairs(maxEdge: Int) throws -> [Pair] {
    let maxM = primitiveMaxM(maxEdge: maxEdge)
    var pairs: [Pair] = []
    // Die Messversion reservierte maxEdge / 5; die Kappe begrenzt Vorabbelegung.
    pairs.reserveCapacity(min(maxEdge / 5, 1_000_000))
    guard maxM >= 2 else { return pairs }
    for m in 2...maxM {
        try Task.checkCancellation()
        for n in 1..<m {
            if n & 255 == 0 { try Task.checkCancellation() }
            guard (m - n) & 1 == 1, gcd(m, n) == 1 else { continue }
            let x = m * m - n * n
            let y = 2 * m * n
            let high = max(x, y)
            if high <= maxEdge { pairs.append(Pair(high: high, low: min(x, y))) }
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
                if isPerfectSquare(sum) { result[a, default: []].append(b) }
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
                if isPerfectSquare(b * b + c * c) { bricks.append(Brick(a: a, b: b, c: c)) }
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

/// Gemeinsamer optionaler Residuenfilter vor der exakten Quadratprüfung.
extension BrickSearchFilters {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Paritätsfilter und zwei ungeraden Kanten.
    func allowsParity(_ a: Int, _ b: Int) -> Bool {
        !contains(.parity) || a & 1 == 0 || b & 1 == 0
    }


    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Residuenfilter und unmöglichem Rest modulo 16.
    func allowsSquareCandidate(_ value: Int) -> Bool {
        guard contains(.residues) else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}
