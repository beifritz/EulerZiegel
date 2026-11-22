import Foundation

/// Mathematisches Verfahren; die Ausführungsart bestimmt BrickSearchMode.
public enum BrickSearchAlgorithm: String, Codable, Sendable {
    case euclid
    case bruteForce = "brute-force"
}

/// Direkte Referenz oder Seitentabelle mit anschließendem scanC.
public enum BrickSearchMode: String, Codable, Sendable {
    case direct
    case sidePairs = "side-pairs"
}

/// Optionale Vorfilter für Brute Force und die MN-Seitenpaare.
public struct BrickSearchFilters: OptionSet, Sendable {
    public let rawValue: UInt8
    /// Erstellt eine Filtermenge; die Suchkonfiguration prüft unbekannte Bits.
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    /// Überspringt zwei ungerade Katheten.
    public static let parity = Self(rawValue: 1)
    /// Verwirft unmögliche Quadratreste modulo 16.
    public static let residues = Self(rawValue: 2)
}

/// Unveränderliche, geprüfte Einstellungen für einen vollständigen Suchlauf.
public struct BrickSearchConfiguration: Sendable {
    public static let defaultAlgorithm: BrickSearchAlgorithm = .euclid
    public static let defaultMode: BrickSearchMode = .sidePairs
    public static let defaultWorkers = 1
    public static let defaultRangeSize = 100_000

    /// Globale Grenzen für alle drei Kanten.
    public let edges: ClosedRange<Int>
    public let algorithm: BrickSearchAlgorithm
    public let mode: BrickSearchMode
    public let filters: BrickSearchFilters
    public let parallel: BrickScanParallelConfiguration

    /// Gibt an, ob die Kombination Bereichsparallelisierung unterstützt.
    public static func supportsParallelism(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) -> Bool {
        mode == .sidePairs
    }

    /// Gibt an, ob Filter für die Kombination verfügbar sind.
    public static func supportsFilters(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode) -> Bool {
        algorithm == .bruteForce || mode == .sidePairs
    }

    /// Erstellt einen geprüften Suchauftrag, bevor ein geschlossener Bereich gebildet wird.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, mindestens start und höchstens EulerCore.maximumEdge.
    ///   - algorithm: Euklid oder Brute Force.
    ///   - mode: Direkte Referenz oder Seitenpaare.
    ///   - filters: Vorfilter für Brute Force oder MN-Seitenpaare.
    ///   - workers: Positive Workerzahl; direkte Referenzen erlauben nur 1.
    ///   - rangeSize: Positive Anzahl größter Kanten pro SidePairs-Bereich.
    /// - Throws: BrickSearchError bei ungültigen Werten oder Kombinationen.
    public init(
        from start: Int, to end: Int,
        algorithm: BrickSearchAlgorithm = Self.defaultAlgorithm,
        mode: BrickSearchMode = Self.defaultMode,
        filters: BrickSearchFilters = [],
        workers: Int = Self.defaultWorkers, rangeSize: Int = Self.defaultRangeSize
    ) throws {
        guard start >= 1, end >= start, end <= EulerCore.maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        let parallel = try BrickScanParallelConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
        guard workers == 1 || Self.supportsParallelism(algorithm: algorithm, mode: mode) else {
            throw BrickSearchError.unsupportedParallelism
        }
        guard filters.rawValue & ~UInt8(3) == 0,
              filters.isEmpty || Self.supportsFilters(algorithm: algorithm, mode: mode) else {
            throw BrickSearchError.invalidFilters
        }
        self.edges = start...end
        self.algorithm = algorithm
        self.mode = mode
        self.filters = filters
        self.parallel = parallel
    }
}

extension EulerCore {
    /// Führt einen geprüften Suchauftrag aus und zählt Tripel im selben Lauf.
    /// - Parameter configuration: Unveränderliche globale Suchkonfiguration.
    /// - Returns: Nach a/b/c sortierte Ziegel einschließlich Skalierungen; direkte Brute Force hat keinen Tripelcount.
    /// - Throws: CancellationError bei Task-Abbruch.
    public static func search(_ configuration: BrickSearchConfiguration) async throws -> BrickScanResult {
        try Task.checkCancellation()
        if configuration.mode == .sidePairs {
            let result = try await searchParallelWithCounts(configuration, parallel: configuration.parallel)
            try Task.checkCancellation()
            return BrickScanResult(bricks: result.bricks, tripletCount: result.sidePairCount)
        }
        let result: BrickScanResult
        switch configuration.algorithm {
        case .euclid:
            result = try EuclidBrickScanner.buildBricks(
                aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound,
                checkCancellation: { try Task.checkCancellation() }
            )
        case .bruteForce:
            result = try BrickScanResult(bricks: BruteForceBrickScanner.scan(
                from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                filters: configuration.filters, checkCancellation: { try Task.checkCancellation() }
            ), tripletCount: nil)
        }
        try Task.checkCancellation()
        return result
    }
}
