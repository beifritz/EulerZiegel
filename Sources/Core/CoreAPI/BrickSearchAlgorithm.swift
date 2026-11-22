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
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    public var workers: Int { parallel.maximumConcurrentTasks }
    /// Anzahl größter Kanten pro SidePairs-Bereich.
    public var rangeSize: Int { parallel.rangeSize }
    let parallel: RangeConfiguration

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
        let parallel = try RangeConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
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
