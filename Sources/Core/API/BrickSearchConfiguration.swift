import Foundation

/// Mathematisches Verfahren; die Ausführungsart bestimmt BrickSearchMode.
public enum BrickSearchAlgorithm: String, Codable, Sendable {
    case euclid
    case bruteForce = "brute-force"
    /// Partner je Kante aus Gaußschen Zahlen; ohne Filter.
    case gaussian
}

/// Direkte Referenz oder Suche über Seitenpaare.
public enum BrickSearchMode: String, Codable, Sendable {
    case direct
    case sidePairs = "side-pairs"
}

/// Varianten der Gauß-Partnererzeugung für Vergleichsmessungen.
///
/// Nur über `@_spi(Experiments) import EulerZiegelCore` sichtbar; die öffentliche
/// API und das Profilformat bleiben unverändert. Alle Varianten liefern dieselben
/// Ziegel; der Standard ist der schnellste geprüfte Weg.
@_spi(Experiments) public struct GaussianVariant: Sendable, Hashable {
    /// Eine Maske je Komplementpaar statt aller Masken.
    public var halvesMasks: Bool
    /// Segmentiertes Sieb je Block statt Probedivision je Kante.
    public var usesSieve: Bool

    /// Erstellt eine Variante; ohne Angaben der Standard.
    /// - Parameters:
    ///   - halvesMasks: Eine Maske je Komplementpaar.
    ///   - usesSieve: Primfaktoren aus dem segmentierten Sieb.
    public init(halvesMasks: Bool = true, usesSieve: Bool = true) {
        self.halvesMasks = halvesMasks
        self.usesSieve = usesSieve
    }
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
    /// Gauß-Variante für Vergleichsmessungen; wirkt nur bei `gaussian`.
    @_spi(Experiments) public var gaussianVariant = GaussianVariant()

    /// Erstellt einen geprüften Suchauftrag, bevor ein geschlossener Bereich gebildet wird.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, mindestens start und höchstens EulerCore.maximumEdge.
    ///   - algorithm: Euklid, Brute Force oder Gauß.
    ///   - mode: Direkte Suche oder Seitenpaare.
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
