import Foundation

/// Erzeugung der Seitenpaare vor dem gemeinsamen scanC.
public enum BrickSidePairGenerator: Sendable {
    case mn
    case bruteForce
}

/// Vorfilter ausschließlich für Brute-Force-Seitenpaare.
public struct BrickSidePairFilters: OptionSet, Sendable {
    public let rawValue: UInt8
    /// Erstellt eine Filtermenge; unbekannte Bits werden beim Suchstart abgelehnt.
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    public static let parity = Self(rawValue: 1)
    public static let residues = Self(rawValue: 2)
}

/// Eindeutige Algorithmusauswahl, unabhängig von der alten Strategie-Kompatibilitäts-API.
public enum BrickSearchAlgorithm: Sendable {
    /// Ursprüngliche Tripelsuche über Euklid; ein Worker.
    case euclid
    /// Direkte Kantenkombinationen; ein Worker.
    case bruteForce(parity: BruteForceParityStrategy)
    /// Seitenpaare und gemeinsames scanC; unterstützt Bereichsparallelisierung.
    case sidePair(generator: BrickSidePairGenerator, filters: BrickSidePairFilters = [])
}

extension EulerCore {
    /// Sucht mit explizitem Algorithmus; der Bereich begrenzt alle drei Kanten.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, höchstens maximumEdge.
    ///   - algorithm: Referenzverfahren oder Seitenpaarsuche.
    ///   - parallel: Nur SidePair verwendet Bereiche; Referenzen erlauben höchstens einen Worker.
    /// - Returns: Nach a/b/c sortierte Ziegel einschließlich Skalierungen.
    /// - Throws: Konfigurationsfehler oder CancellationError.
    public static func runScanAsync(
        from start: Int, to end: Int, algorithm: BrickSearchAlgorithm,
        parallel: BrickScanParallelConfiguration? = nil
    ) async throws -> [Brick] {
        try await runScanWithCountsAsync(from: start, to: end, algorithm: algorithm, parallel: parallel).bricks
    }

    /// Sucht und zählt Tripel beziehungsweise Seitenpaare im selben Lauf.
    /// - Parameters:
    ///   - start: Kleinste eingeschlossene Kante.
    ///   - end: Größte eingeschlossene Kante.
    ///   - algorithm: Eindeutige Algorithmusauswahl.
    ///   - parallel: Bereichskonfiguration; Referenzen erlauben nur einen Worker.
    /// - Returns: Ziegel und Count; nur direkte Brute Force liefert nil als Count.
    /// - Throws: BrickSearchError oder CancellationError.
    public static func runScanWithCountsAsync(
        from start: Int, to end: Int, algorithm: BrickSearchAlgorithm,
        parallel: BrickScanParallelConfiguration? = nil
    ) async throws -> BrickScanResult {
        try Task.checkCancellation()
        guard start >= 1, end >= start, end <= maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        switch algorithm {
        case .euclid:
            guard parallel == nil || parallel?.maximumConcurrentTasks == 1 else {
                throw BrickSearchError.unsupportedParallelism
            }
            let result = try EuclidBrickScanner.buildBricks(
                aStart: start, aEnd: end, checkCancellation: { try Task.checkCancellation() }
            )
            try Task.checkCancellation()
            return result
        case .bruteForce(let parity):
            guard parallel == nil || parallel?.maximumConcurrentTasks == 1 else {
                throw BrickSearchError.unsupportedParallelism
            }
            let bricks = try BruteForceBrickScanner.scan(
                from: start, to: end, parityStrategy: parity,
                checkCancellation: { try Task.checkCancellation() }
            )
            try Task.checkCancellation()
            return BrickScanResult(bricks: bricks, tripletCount: nil)
        case .sidePair(let generator, let filters):
            guard filters.rawValue & ~UInt8(3) == 0 else {
                throw BrickSearchError.invalidFilters
            }
            let method: SidePairMethod
            switch generator {
            case .mn:
                guard filters.isEmpty else { throw BrickSearchError.invalidFilters }
                method = .mn
            case .bruteForce: method = .bruteForce
            }
            let configuration = try SearchConfiguration(
                edges: start...end, method: method,
                bruteForceFilters: BruteForceFilters(rawValue: filters.rawValue)
            )
            let result: SearchResult
            if let parallel {
                let options = try ParallelConfiguration(
                    rangeSize: parallel.rangeSize, maximumConcurrentTasks: parallel.maximumConcurrentTasks
                )
                result = try await searchParallelWithCounts(configuration, parallel: options)
            } else {
                result = try await searchWithCounts(configuration)
            }
            var bricks: [Brick] = []
            bricks.reserveCapacity(result.bricks.count)
            for (index, brick) in result.bricks.enumerated() {
                if index & 255 == 0 { try Task.checkCancellation() }
                bricks.append(Brick(a: brick.a, b: brick.b, c: brick.c))
            }
            try Task.checkCancellation()
            return BrickScanResult(bricks: bricks, tripletCount: result.sidePairCount)
        }
    }
}
