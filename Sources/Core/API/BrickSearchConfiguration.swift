import Foundation

/// Mathematisches Verfahren; die Ausführungsart bestimmt BrickSearchMode.
public enum BrickSearchAlgorithm: String, Codable, Sendable, CaseIterable {
    case euclid
    case bruteForce = "brute-force"
    /// Partner je Kante aus Gaußschen Zahlen.
    case gaussian

    /// Anzeigename für Bedienoberflächen, z. B. „Brute Force“.
    public var title: String {
        switch self {
        case .euclid: "Euklid"
        case .bruteForce: "Brute Force"
        case .gaussian: "Gauß"
        }
    }
}

/// Direkte Referenz oder Suche über Seitenpaare.
public enum BrickSearchMode: String, Codable, Sendable, CaseIterable {
    case direct
    case sidePairs = "side-pairs"

    /// Anzeigename für Bedienoberflächen, z. B. „Direkt“.
    public var title: String {
        switch self {
        case .direct: "Direkt"
        case .sidePairs: "SidePairs"
        }
    }
}

/// Unveränderliche, geprüfte Einstellungen für einen vollständigen Suchlauf.
public struct BrickSearchConfiguration: Sendable {
    /// Standardverfahren, wenn keines gewählt ist.
    public static let defaultAlgorithm: BrickSearchAlgorithm = .euclid
    /// Standardausführungsart, wenn keine gewählt ist.
    public static let defaultMode: BrickSearchMode = .sidePairs
    /// Standardzahl gleichzeitiger Worker.
    public static let defaultWorkers = 1
    /// Standardbereichsgröße größter Kanten je Worker-Aufgabe.
    public static let defaultRangeSize = 100_000

    /// Globale Grenzen für alle drei Kanten.
    public let edges: ClosedRange<Edge>
    /// Gewähltes mathematisches Verfahren.
    public let algorithm: BrickSearchAlgorithm
    /// Gewählte Ausführungsart.
    public let mode: BrickSearchMode
    /// Vollständige Optionen des Suchwegs; jede Achse hat genau einen Wert.
    public let options: BrickSearchOptions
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
    ///   - mode: Direkte Suche oder Seitenpaare.
    ///   - options: Gewählte Optionen; fehlende Achsen erhalten ihren Standard (siehe `BrickSearchPath.options`).
    ///   - workers: Positive maximale Anzahl gleichzeitig berechneter Bereiche.
    ///   - rangeSize: Positive Anzahl größter Kanten pro Bereich.
    /// - Throws: BrickSearchError bei ungültigen Werten, unbekannten Optionen oder fehlendem Suchweg.
    public init(
        from start: Edge, to end: Edge,
        algorithm: BrickSearchAlgorithm = Self.defaultAlgorithm,
        mode: BrickSearchMode = Self.defaultMode,
        options: BrickSearchOptions = [:],
        workers: Int = Self.defaultWorkers, rangeSize: Int = Self.defaultRangeSize
    ) throws {
        guard start >= 1, end >= start, end <= EulerCore.maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        let parallel = try RangeConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
        guard let path = BrickSearchPath.find(algorithm: algorithm, mode: mode) else {
            throw BrickSearchError.unsupportedPath("\(algorithm.rawValue)/\(mode.rawValue)")
        }
        self.edges = start...end
        self.algorithm = algorithm
        self.mode = mode
        self.options = try path.resolve(options)
        self.parallel = parallel
    }

    /// Gewählter Wert einer Achse; ohne Wert (z. B. Achse eines anderen Suchwegs) ihr Standard.
    func option(_ axis: BrickSearchOptionAxis) -> String {
        options[axis.key] ?? axis.defaultValue
    }
}
