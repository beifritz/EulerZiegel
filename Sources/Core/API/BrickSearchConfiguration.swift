import Foundation

/// Mathematisches Verfahren; die Ausführungsart bestimmt BrickSearchMode.
public enum BrickSearchAlgorithm: String, Codable, Sendable {
    case euclid
    case bruteForce = "brute-force"
    /// Partner je Kante aus Gaußschen Zahlen; nur mit Seitenpaaren und ohne Filter.
    case gaussian
}

/// Direkte Referenz oder Suche über Seitenpaare.
public enum BrickSearchMode: String, Codable, Sendable {
    case direct
    case sidePairs = "side-pairs"
}

/// Unveränderliche, geprüfte Einstellungen für einen vollständigen Suchlauf.
public struct BrickSearchConfiguration: Sendable {
    public static let defaultAlgorithm: BrickSearchAlgorithm = .euclid
    public static let defaultMode: BrickSearchMode = .sidePairs
    public static let defaultWorkers = 1
    public static let defaultRangeSize = 100_000

    /// Globale Grenzen für alle drei Kanten.
    public let edges: ClosedRange<Edge>
    /// Gewähltes mathematisches Verfahren.
    public let algorithm: BrickSearchAlgorithm
    /// Gewählte Ausführungsart.
    public let mode: BrickSearchMode
    /// Gewählte optionale Filter.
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
    ///   - algorithm: Euklid, Brute Force oder Gauß.
    ///   - mode: Direkte Referenz oder Seitenpaare; bei Gauß nur Seitenpaare.
    ///   - filters: Optionale Paritäts- und Residuenfilter für Brute Force; bei Euklid und Gauß leer.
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
        // Suchweg und Filter aus der gemeinsamen Fähigkeitstabelle; Fehlerfälle bleiben je Verfahren benannt.
        guard let capabilities = BrickSearchCapabilities.of(algorithm: algorithm, mode: mode),
              filters.isSubset(of: capabilities.filters) else {
            throw algorithm == .euclid ? BrickSearchError.unsupportedEuclidFilters : BrickSearchError.unsupportedGaussianConfiguration
        }
        self.edges = start...end
        self.algorithm = algorithm
        self.mode = mode
        self.filters = filters
        self.parallel = parallel
    }
}
