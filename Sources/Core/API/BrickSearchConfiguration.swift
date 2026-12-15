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

    /// Bevorzugte Ausführungsart des Verfahrens (schnellster Suchweg), Standard bei fehlender Wahl.
    public var preferredMode: BrickSearchMode {
        guard let path = BrickSearchPath.all.first(where: { $0.algorithm == self && $0.isPreferred }) else {
            preconditionFailure("Verfahren \(rawValue) ohne bevorzugten Suchweg")
        }
        return path.mode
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
    public static let defaultAlgorithm: BrickSearchAlgorithm = .gaussian
    /// Standardausführungsart: bevorzugter Weg des Standardverfahrens.
    public static var defaultMode: BrickSearchMode { defaultAlgorithm.preferredMode }
    /// Standardzahl gleichzeitiger Worker.
    public static let defaultWorkers = 1
    /// Standardbereichsgröße größter Kanten je Worker-Aufgabe.
    public static let defaultRangeSize = 100_000

    /// Globale Grenzen für alle drei Kanten.
    public let edges: ClosedRange<Edge>
    /// Ausgewählte Bereiche größter Kanten, aufsteigend und disjunkt; ohne Auswahl `[edges]`.
    ///
    /// Die globale Untergrenze gilt weiter für alle Kanten: Im Bereich `200...240`
    /// von `1...240` liegt z. B. der Ziegel `(240, 117, 44)`.
    public let selection: [ClosedRange<Edge>]
    /// Gewähltes mathematisches Verfahren.
    public let algorithm: BrickSearchAlgorithm
    /// Gewählte Ausführungsart.
    public let mode: BrickSearchMode
    /// Vollständige Optionen des Suchwegs; jede Achse hat genau einen Wert.
    public let options: BrickSearchOptions
    /// Ob nur primitive Ziegel (ggT = 1) gemeldet werden. Suchwege mit eigenem Schnellpfad
    /// überspringen dafür Kanten und Paare; die übrigen filtern ihre Treffer je Bereich.
    /// Gehört nicht zur Ergebnisreihe, weil die Ablage ohnehin nur primitive Ziegel speichert.
    public let primitiveOnly: Bool
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    public var workers: Int { parallel.maximumConcurrentTasks }
    /// Anzahl größter Kanten pro Bereich.
    public var rangeSize: Int { parallel.rangeSize }
    let parallel: RangeConfiguration

    /// Ob nur ein Teil der globalen Grenzen gesucht wird.
    public var isPartial: Bool { selection != [edges] }

    /// Erstellt einen geprüften Suchauftrag, bevor ein geschlossener Bereich gebildet wird.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, mindestens start und höchstens EulerCore.maximumEdge.
    ///   - algorithm: Euklid, Brute Force oder Gauß.
    ///   - mode: Direkte Suche oder Seitenpaare; nil wählt den bevorzugten Weg des Verfahrens.
    ///   - options: Gewählte Optionen; fehlende Achsen erhalten ihren Standard (siehe `BrickSearchPath.options`).
    ///   - workers: Positive maximale Anzahl gleichzeitig berechneter Bereiche.
    ///   - rangeSize: Positive Anzahl größter Kanten pro Bereich.
    ///   - selection: Bereiche größter Kanten innerhalb von `start...end`, aufsteigend und
    ///     disjunkt (angrenzend erlaubt); nil sucht den gesamten Bereich.
    ///   - primitiveOnly: Nur primitive Ziegel melden.
    /// - Throws: BrickSearchError bei ungültigen Werten, unbekannten Optionen oder fehlendem Suchweg.
    public init(
        from start: Edge, to end: Edge,
        algorithm: BrickSearchAlgorithm = Self.defaultAlgorithm,
        mode: BrickSearchMode? = nil,
        options: BrickSearchOptions = [:],
        workers: Int = Self.defaultWorkers, rangeSize: Int = Self.defaultRangeSize,
        selection: [ClosedRange<Edge>]? = nil,
        primitiveOnly: Bool = false
    ) throws {
        guard start >= 1, end >= start, end <= EulerCore.maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        let parallel = try RangeConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers)
        let mode = mode ?? algorithm.preferredMode
        guard let path = BrickSearchPath.find(algorithm: algorithm, mode: mode) else {
            throw BrickSearchError.unsupportedPath("\(algorithm.rawValue)/\(mode.rawValue)")
        }
        let edges = start...end
        let selection = selection ?? [edges]
        guard !selection.isEmpty,
              selection.allSatisfy({ edges.contains($0.lowerBound) && edges.contains($0.upperBound) }),
              zip(selection, selection.dropFirst()).allSatisfy({ $0.upperBound < $1.lowerBound }) else {
            throw BrickSearchError.invalidSelection
        }
        self.edges = edges
        self.selection = selection
        self.algorithm = algorithm
        self.mode = mode
        self.options = try path.resolve(options)
        self.primitiveOnly = primitiveOnly
        self.parallel = parallel
    }

    /// Gewählter Wert einer Achse; ohne Wert (z. B. Achse eines anderen Suchwegs) ihr Standard.
    func option(_ axis: BrickSearchOptionAxis) -> String {
        options[axis.key] ?? axis.defaultValue
    }

    /// Anzahl der Arbeitsbereiche: jeder ausgewählte Bereich in Stücken zu `rangeSize`.
    var workRangeCount: Int {
        selection.reduce(0) { $0 + ($1.count - 1) / rangeSize + 1 }
    }

    /// Arbeitsbereiche in aufsteigender Reihenfolge; jeder ausgewählte Bereich wird ab
    /// seiner eigenen Untergrenze zerlegt, das letzte Stück kann kürzer sein.
    var workRanges: WorkRanges { WorkRanges(selection: selection, size: rangeSize) }
}

/// Schrittweise erzeugte Arbeitsbereiche einer Bereichsauswahl.
///
/// Kein Array über alle Stücke, damit kleine Bereichsgrößen keinen großen Speicher belegen.
struct WorkRanges: Sequence, IteratorProtocol, Sendable {
    private let selection: [ClosedRange<Edge>]
    private let size: Int
    private var index = 0
    private var nextStart: Edge?

    /// - Parameters:
    ///   - selection: Aufsteigende, disjunkte Bereiche.
    ///   - size: Positive Bereichsgröße.
    init(selection: [ClosedRange<Edge>], size: Int) {
        self.selection = selection
        self.size = size
        nextStart = selection.first?.lowerBound
    }

    /// Nächstes Stück oder nil am Ende der Auswahl.
    mutating func next() -> ClosedRange<Edge>? {
        guard index < selection.count, let start = nextStart else { return nil }
        let upper = selection[index].upperBound
        let end = start + Swift.min(size - 1, upper - start)
        if end < upper {
            nextStart = end + 1
        } else {
            index += 1
            nextStart = index < selection.count ? selection[index].lowerBound : nil
        }
        return start...end
    }
}
