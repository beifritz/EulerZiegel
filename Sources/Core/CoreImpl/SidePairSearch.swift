/// Suchkern aus dem Experiment EulerZiegel-MN-Array, Stand ac80aa4.
/// Interne Implementierung; öffentliche Aufrufe erfolgen über EulerCore.
/// Fehler bei ungültiger Suchkonfiguration.
enum SearchError: Error, Equatable, Sendable {
    case invalidEdgeRange
    case invalidParallelConfiguration
}

enum SidePairMethod: Sendable {
    case mn
    case bruteForce
}

/// Optionale Vorfilter für die Brute-Force-Seitenpaarerzeugung.
struct BruteForceFilters: OptionSet, Sendable {
    let rawValue: UInt8

    init(rawValue: UInt8) { self.rawValue = rawValue }

    /// Überspringt Paare aus zwei ungeraden Kanten.
    static let parity = Self(rawValue: 1 << 0)
    /// Verwirft Quadratsummen mit unmöglichem Rest modulo 16.
    static let residues = Self(rawValue: 1 << 1)
}

/// Konfiguration der Eulerziegel-Suche.
/// Der inklusive Suchbereich begrenzt alle drei Kanten.
/// Auf 64-Bit-Plattformen gilt: 1...2_147_483_647.
struct SearchConfiguration: Sendable {
	/// Größte Kantenlänge, für die 2 * a² ≤ Int64.max gilt.
	/// Berücksichtigt ausschließlich die Flächendiagonalen.
	/// Die Raumdiagonale kann bei Bedarf mit UInt64 berechnet werden.
	///
	/// Alte Grenze einschließlich Raumdiagonale:
	/// 3 * a² ≤ Int64.max → 1_753_413_056.
	static let maximumEdge = Int(Int32.max)
	let edges: ClosedRange<Int>
    let method: SidePairMethod
    /// Wirkt nur bei Brute Force; ohne Angabe sind alle Filter ausgeschaltet.
    let bruteForceFilters: BruteForceFilters

    init(edges: ClosedRange<Int>, method: SidePairMethod = .mn, bruteForceFilters: BruteForceFilters = []) throws {
        guard edges.lowerBound >= 1, edges.upperBound <= Self.maximumEdge else {
            throw SearchError.invalidEdgeRange
        }
        self.edges = edges
        self.method = method
        self.bruteForceFilters = bruteForceFilters
    }
}

struct ParallelConfiguration: Sendable {
    let rangeSize: Int
    let maximumConcurrentTasks: Int

    init(rangeSize: Int, maximumConcurrentTasks: Int) throws {
        guard rangeSize > 0, maximumConcurrentTasks > 0 else {
            throw SearchError.invalidParallelConfiguration
        }
        self.rangeSize = rangeSize
        self.maximumConcurrentTasks = maximumConcurrentTasks
    }
}

struct EulerBrick: Sendable, Hashable, Comparable {
    let a: Int
    let b: Int
    let c: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.a, lhs.b, lhs.c) < (rhs.a, rhs.b, rhs.c)
    }
}

/// Ziegel und Anzahl gültiger Seitenpaare einschließlich Skalierungen.
struct SearchResult: Sendable {
    let bricks: [EulerBrick]
    let sidePairCount: Int
}

struct RangeResult: Sendable {
    let largestEdgeRange: ClosedRange<Int>
    let bricks: [EulerBrick]
    let sidePairCount: Int

    init(largestEdgeRange: ClosedRange<Int>, bricks: [EulerBrick], sidePairCount: Int = 0) {
        self.largestEdgeRange = largestEdgeRange
        self.bricks = bricks
        self.sidePairCount = sidePairCount
    }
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

private func sidePairGCD(_ x: Int, _ y: Int) -> Int {
    var (a, b) = (x, y)
    while b != 0 { (a, b) = (b, a % b) }
    return a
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
            guard (m - n) & 1 == 1, sidePairGCD(m, n) == 1 else { continue }
            let x = m * m - n * n
            let y = 2 * m * n
            let high = max(x, y)
            if high <= maxEdge { pairs.append(Pair(high: high, low: min(x, y))) }
        }
    }
    return pairs
}

func sidePairs(configuration: SearchConfiguration, largestEdges: ClosedRange<Int>, primitives: [Pair]) throws -> SidePairs {
    var result: SidePairs = [:]
    let minimum = configuration.edges.lowerBound
    switch configuration.method {
    case .mn:
        for (index, pair) in primitives.enumerated() {
            if index & 255 == 0 { try Task.checkCancellation() }
            let first = (largestEdges.lowerBound - 1) / pair.high + 1
            let last = largestEdges.upperBound / pair.high
            guard first <= last else { continue }
            for scale in first...last {
                if scale & 255 == 0 { try Task.checkCancellation() }
                let low = pair.low * scale
                if low >= minimum { result[pair.high * scale, default: []].append(low) }
            }
        }
    case .bruteForce:
        for a in largestEdges {
            try Task.checkCancellation()
            guard minimum < a else { continue }
            let square = a * a
            for b in minimum..<a {
                if b & 255 == 0 { try Task.checkCancellation() }
                if configuration.bruteForceFilters.contains(.parity), a & 1 == 1, b & 1 == 1 { continue }
                let sum = square + b * b
                if configuration.bruteForceFilters.contains(.residues) {
                    let residue = sum & 15
                    if residue != 0 && residue != 1 && residue != 4 && residue != 9 { continue }
                }
                if isPerfectSquare(sum) { result[a, default: []].append(b) }
            }
        }
    }
    return result
}

func scanC(_ pairs: SidePairs) throws -> [EulerBrick] {
    var bricks: [EulerBrick] = []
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
                if isPerfectSquare(b * b + c * c) { bricks.append(EulerBrick(a: a, b: b, c: c)) }
            }
        }
    }
    return bricks.sorted()
}

private func prepare(_ configuration: SearchConfiguration) throws -> [Pair] {
    try Task.checkCancellation()
    switch configuration.method {
    case .mn: return try primitivePairs(maxEdge: configuration.edges.upperBound)
    case .bruteForce: return []
    }
}

/// Sucht seriell; das Ergebnis ist aufsteigend nach a, b und c sortiert.
func search(_ configuration: SearchConfiguration) async throws -> [EulerBrick] {
    try await searchWithCounts(configuration).bricks
}

/// Sucht seriell und zählt Seitenpaare aus derselben Seitentabelle.
/// - Parameter configuration: Globaler Suchbereich und Verfahren.
/// - Returns: Sortierte Ziegel und Anzahl der Paare mit beiden Katheten im Bereich.
/// - Throws: CancellationError bei Task-Abbruch.
func searchWithCounts(_ configuration: SearchConfiguration) async throws -> SearchResult {
    let primitives = try prepare(configuration)
    return try searchRange(configuration, range: configuration.edges, primitives: primitives)
}

private func searchRange(_ configuration: SearchConfiguration, range: ClosedRange<Int>, primitives: [Pair]) throws -> SearchResult {
    let pairs = try sidePairs(configuration: configuration, largestEdges: range, primitives: primitives)
    var count = 0
    for partners in pairs.values {
        try Task.checkCancellation()
        count += partners.count
    }
    return try SearchResult(bricks: scanC(pairs), sidePairCount: count)
}

/// Bereichsergebnisse in Abschlussreihenfolge innerhalb jeder begrenzten Gruppe.
/// Ein Iterator führt jeweils höchstens eine Gruppe aus; bei vorzeitigem Ende
/// bleiben keine Hintergrundaufgaben zurück. Iteratoren sind unabhängig.
struct RangeResults: AsyncSequence, Sendable {
    typealias Element = RangeResult
    let configuration: SearchConfiguration
    let parallel: ParallelConfiguration
    let worker: @Sendable (SearchConfiguration, ClosedRange<Int>, [Pair]) async throws -> RangeResult

    struct AsyncIterator: AsyncIteratorProtocol {
        let configuration: SearchConfiguration
        let parallel: ParallelConfiguration
        let worker: @Sendable (SearchConfiguration, ClosedRange<Int>, [Pair]) async throws -> RangeResult
        var primitives: [Pair]?
        var nextEdge: Int?
        var pending: [RangeResult] = []
        var pendingIndex = 0

        mutating func next() async throws -> RangeResult? {
            try Task.checkCancellation()
            if pendingIndex < pending.count {
                defer { pendingIndex += 1 }
                return pending[pendingIndex]
            }
            // Die ausgegebene Gruppe vor der nächsten Berechnung und am Ende freigeben.
            pending = []
            pendingIndex = 0
            guard var start = nextEdge else { return nil }
            if primitives == nil { primitives = try prepare(configuration) }
            let pairs = primitives ?? []
            let upper = configuration.edges.upperBound
            if parallel.maximumConcurrentTasks == 1 {
                let end = start + Swift.min(parallel.rangeSize - 1, upper - start)
                nextEdge = end == upper ? nil : end + 1
                let result = try await worker(configuration, start...end, pairs)
                try Task.checkCancellation()
                return result
            }
            var ranges: [ClosedRange<Int>] = []
            while ranges.count < parallel.maximumConcurrentTasks {
                let end = start + Swift.min(parallel.rangeSize - 1, upper - start)
                ranges.append(start...end)
                if end == upper { nextEdge = nil; break }
                start = end + 1
                nextEdge = start
            }
            let config = configuration
            let execute = worker
            pending = try await withThrowingTaskGroup(of: RangeResult.self) { group in
                for range in ranges {
                    group.addTask {
                        try await execute(config, range, pairs)
                    }
                }
                var results: [RangeResult] = []
                for try await result in group { results.append(result) }
                return results
            }
            try Task.checkCancellation()
            pendingIndex = 1
            return pending.first
        }
    }

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(configuration: configuration, parallel: parallel, worker: worker, nextEdge: configuration.edges.lowerBound)
    }
}

/// Erstellt eine nachfragegesteuerte Folge; die Bereichsreihenfolge ist nicht garantiert.
func searchRanges(_ configuration: SearchConfiguration, parallel: ParallelConfiguration) -> RangeResults {
    RangeResults(configuration: configuration, parallel: parallel) { config, range, pairs in
        let result = try searchRange(config, range: range, primitives: pairs)
        return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
    }
}

/// Sammelt alle parallelen Bereichsergebnisse und sortiert sie nach a, b und c.
func searchParallel(_ configuration: SearchConfiguration, parallel: ParallelConfiguration) async throws -> [EulerBrick] {
    try await searchParallelWithCounts(configuration, parallel: parallel).bricks
}

/// Sammelt Ergebnisse und Counts disjunkter Bereiche.
/// - Parameters:
///   - configuration: Globaler Suchbereich und Verfahren.
///   - parallel: Bereichsgröße und maximale Workerzahl.
/// - Returns: Sortierte Ziegel und Seitenpaaranzahl einschließlich Skalierungen.
/// - Throws: CancellationError bei Task-Abbruch.
func searchParallelWithCounts(_ configuration: SearchConfiguration, parallel: ParallelConfiguration) async throws -> SearchResult {
    var bricks: [EulerBrick] = []
    var count = 0
    for try await result in searchRanges(configuration, parallel: parallel) {
        bricks.append(contentsOf: result.bricks)
        count += result.sidePairCount
    }
    try Task.checkCancellation()
    return SearchResult(bricks: bricks.sorted(), sidePairCount: count)
}
