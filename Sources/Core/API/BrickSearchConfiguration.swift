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

/// Optionale Vorfilter für alle Suchwege.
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
    public let edges: ClosedRange<Edge>
    public let algorithm: BrickSearchAlgorithm
    public let mode: BrickSearchMode
    public let filters: BrickSearchFilters
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    public var workers: Int { parallel.maximumConcurrentTasks }
    /// Anzahl größter Kanten pro Bereich.
    public var rangeSize: Int { parallel.rangeSize }
    let parallel: RangeConfiguration

    /// Erstellt einen geprüften Suchauftrag, bevor ein geschlossener Bereich gebildet wird.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, mindestens start und höchstens EulerCore.maximumEdge.
    ///   - algorithm: Euklid oder Brute Force.
    ///   - mode: Direkte Referenz oder Seitenpaare.
    ///   - filters: Optionale Paritäts- und Residuenfilter für alle Suchwege.
    ///   - workers: Positive maximale Anzahl gleichzeitig berechneter Bereiche.
    ///   - rangeSize: Positive Anzahl größter Kanten pro Bereich.
    /// - Throws: BrickSearchError bei ungültigen Werten oder Kombinationen.
    public init(
        from start: Edge, to end: Edge,
        algorithm: BrickSearchAlgorithm = Self.defaultAlgorithm,
        mode: BrickSearchMode = Self.defaultMode,
        filters: BrickSearchFilters = [],
        workers: Int = Self.defaultWorkers, rangeSize: Int = Self.defaultRangeSize
    ) throws {
        guard start >= 1, end >= start, end <= EulerCore.maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        let parallel = try RangeConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
        guard filters.isSubset(of: [.parity, .residues]) else {
            throw BrickSearchError.invalidFilters
        }
        self.edges = start...end
        self.algorithm = algorithm
        self.mode = mode
        self.filters = filters
        self.parallel = parallel
    }
}
