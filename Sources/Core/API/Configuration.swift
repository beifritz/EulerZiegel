import Foundation

extension EulerCore {
    /// Mathematisches Verfahren; die Ausführungsart bestimmt EulerCore.Mode.
    public enum Algorithm: String, Codable, Sendable, CaseIterable {
        case euclid
        case bruteForce = "brute-force"
        /// Partner je Kante aus Gaußschen Zahlen.
        case gaussian
        /// Dritte Kante aus den Teilern eines Kantenquadrats (Teilerverfahren).
        case divisor

        /// Anzeigename für Bedienoberflächen, z. B. „Brute Force“.
        public var title: String {
            switch self {
            case .euclid: String(localized: "Euklid", bundle: #bundle)
            case .bruteForce: String(localized: "Brute Force", bundle: #bundle)
            case .gaussian: String(localized: "Gauß", bundle: #bundle)
            case .divisor: String(localized: "Teiler", bundle: #bundle)
            }
        }

        /// Bevorzugte Ausführungsart des Verfahrens (schnellster Suchweg), Standard bei fehlender Wahl.
        public var preferredMode: EulerCore.Mode {
            guard let path = EulerCore.Path.all.first(where: { $0.algorithm == self && $0.isPreferred }) else {
                preconditionFailure("Verfahren \(rawValue) ohne bevorzugten Suchweg")
            }
            return path.mode
        }
    }
}

extension EulerCore {
    /// Direkte Referenz oder Suche über Seitenpaare.
    public enum Mode: String, Codable, Sendable, CaseIterable {
        case direct
        case sidePairs = "side-pairs"

        /// Anzeigename für Bedienoberflächen, z. B. „Direkt“.
        public var title: String {
            switch self {
            case .direct: String(localized: "Direkt", bundle: #bundle)
            case .sidePairs: String(localized: "SidePairs", bundle: #bundle)
            }
        }
    }
}

extension EulerCore {
    /// Task-Priorität eines Laufs; Ausführungsparameter, nicht Teil des Suchvertrags.
    ///
    /// Sichtbar „Vordergrund“, „Nebenher“ und „Hintergrund“ (Experiment `lange-laeufe`).
    public enum Priority: String, CaseIterable, Sendable, Codable {
        /// Volle Rechenleistung (`.userInitiated`), Standard.
        case foreground
        /// Neben anderer Arbeit, etwa einem Xcode-Build (`.utility`).
        case alongside
        /// Nur, wenn der Rechner sonst nichts zu tun hat (`.background`).
        case idle

        /// Zugehörige Swift-Task-Priorität.
        public var taskPriority: TaskPriority {
            switch self {
            case .foreground: .userInitiated
            case .alongside: .utility
            case .idle: .background
            }
        }
    }
}

extension EulerCore {
    /// Unveränderliche, geprüfte Einstellungen für einen vollständigen Suchlauf.
    public struct Configuration: Sendable {
        /// Standardverfahren, wenn keines gewählt ist.
        public static let defaultAlgorithm: EulerCore.Algorithm = .gaussian
        /// Standardausführungsart: bevorzugter Weg des Standardverfahrens.
        public static var defaultMode: EulerCore.Mode { defaultAlgorithm.preferredMode }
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
        public let algorithm: EulerCore.Algorithm
        /// Gewählte Ausführungsart.
        public let mode: EulerCore.Mode
        /// Vollständige Optionen des Suchwegs; jede Achse hat genau einen Wert.
        public let options: EulerCore.Options
        /// Maximale Anzahl gleichzeitig berechneter Bereiche.
        public var workers: Int { parallel.maximumConcurrentTasks }
        /// Anzahl größter Kanten pro Bereich.
        public var rangeSize: Int { parallel.rangeSize }
        /// Liefertakt gesteuerter Läufe; Ausführungsparameter, nicht Teil des Suchvertrags.
        public var tick: Duration { parallel.tick }
        /// Task-Priorität der Rechentasks; Ausführungsparameter, nicht Teil des Suchvertrags.
        public var priority: EulerCore.Priority { parallel.priority }
        let parallel: RangeConfiguration


        /// Erstellt einen geprüften Suchauftrag, bevor ein geschlossener Bereich gebildet wird.
        /// - Parameters:
        ///   - start: Kleinste Kante, mindestens 1.
        ///   - end: Größte Kante, mindestens start und höchstens EulerCore.maximumEdge.
        ///   - algorithm: Euklid, Brute Force oder Gauß.
        ///   - mode: Direkte Suche oder Seitenpaare; nil wählt den bevorzugten Weg des Verfahrens.
        ///   - options: Gewählte Optionen; fehlende Achsen erhalten ihren Standard (siehe `EulerCore.Path.options`).
        ///   - workers: Positive maximale Anzahl gleichzeitig berechneter Bereiche.
        ///   - rangeSize: Positive Anzahl größter Kanten pro Bereich.
        ///   - tick: Positiver Liefertakt, wenn eine `RunControl` die Vergabe steuert; Standard 1 s.
        ///   - priority: Task-Priorität der Rechentasks; Standard `.foreground`.
        ///   - selection: Bereiche größter Kanten innerhalb von `start...end`, aufsteigend und
        ///     disjunkt (angrenzend erlaubt); nil sucht den gesamten Bereich.
        /// - Throws: EulerCore.Error bei ungültigen Werten, unbekannten Optionen oder fehlendem Suchweg.
        public init(
            from start: Edge, to end: Edge,
            algorithm: EulerCore.Algorithm = Self.defaultAlgorithm,
            mode: EulerCore.Mode? = nil,
            options: EulerCore.Options = [:],
            workers: Int = Self.defaultWorkers, rangeSize: Int = Self.defaultRangeSize,
            tick: Duration = .seconds(1),
            priority: EulerCore.Priority = .foreground,
            selection: [ClosedRange<Edge>]? = nil
        ) throws {
            guard start >= 1, end >= start, end <= EulerCore.maximumEdge else {
                throw EulerCore.Error.invalidEdgeRange(start: start, end: end)
            }
            let parallel = try RangeConfiguration(rangeSize: rangeSize, maximumConcurrentTasks: workers, tick: tick, priority: priority)
            let mode = mode ?? algorithm.preferredMode
            guard let path = EulerCore.Path.find(algorithm: algorithm, mode: mode) else {
                throw EulerCore.Error.unsupportedPath("\(algorithm.rawValue)/\(mode.rawValue)")
            }
            let edges = start...end
            let selection = selection ?? [edges]
            guard !selection.isEmpty else { throw EulerCore.Error.emptySelection }
            if let outside = selection.first(where: { !edges.contains($0.lowerBound) || !edges.contains($0.upperBound) }) {
                throw EulerCore.Error.selectionOutsideEdges(outside, edges: edges)
            }
            if let (first, second) = zip(selection, selection.dropFirst()).first(where: { $0.upperBound >= $1.lowerBound }) {
                throw EulerCore.Error.overlappingSelection(first, second)
            }
            self.edges = edges
            self.selection = selection
            self.algorithm = algorithm
            self.mode = mode
            self.options = try path.resolve(options)
            self.parallel = parallel
        }

        /// Gewählter Wert einer Achse; ohne Wert (z. B. Achse eines anderen Suchwegs) ihr Standard.
        func option(_ axis: EulerCore.OptionAxis) -> String {
            options[axis.key] ?? axis.defaultValue
        }

        /// Zählt die Rasterzellen, die ein Auswahlintervall schneidet.
        /// - Parameters:
        ///   - range: Auswahl mit positiven Kanten.
        ///   - size: Positive Paketgröße.
        /// - Returns: Anzahl der Pakete einschließlich angeschnittener Randpakete.
        public static func packageCount(in range: ClosedRange<Edge>, size: Int) -> Int {
            (range.upperBound - 1) / size - (range.lowerBound - 1) / size + 1
        }

        /// Anzahl der Pakete über alle Auswahlintervalle.
        var workRangeCount: Int {
            selection.reduce(0) { $0 + Self.packageCount(in: $1, size: rangeSize) }
        }

        /// Arbeitsbereiche in aufsteigender Reihenfolge; am Raster ab Kante 1 und an der Auswahl geschnitten.
        var workRanges: WorkRanges { WorkRanges(selection: selection, size: rangeSize) }

        /// Paket, in dem eine Kante liegt; dieselbe Zerlegung wie die Arbeitsbereiche.
        /// - Parameter edge: Größte Kante.
        /// - Returns: Paket aus `selection` in Stücken zu `rangeSize`; nil außerhalb der Auswahl.
        public func package(containing edge: Edge) -> ClosedRange<Edge>? {
            var low = 0
            var high = selection.count - 1
            while low <= high {
                let middle = (low + high) / 2
                let range = selection[middle]
                if edge < range.lowerBound {
                    high = middle - 1
                } else if edge > range.upperBound {
                    low = middle + 1
                } else {
                    return WorkRanges.package(at: edge, within: range, size: rangeSize)
                }
            }
            return nil
        }
    }
}

/// Schrittweise erzeugte Arbeitsbereiche einer Bereichsauswahl.
///
/// Kein Array über alle Stücke, damit kleine Paketgrößen keinen großen Speicher belegen.
struct WorkRanges: Sequence, IteratorProtocol, Sendable {
    private let selection: [ClosedRange<Edge>]
    private let size: Int
    private var index = 0
    private var nextStart: Edge?

    /// - Parameters:
    ///   - selection: Aufsteigende, disjunkte Bereiche.
    ///   - size: Positive Paketgröße.
    init(selection: [ClosedRange<Edge>], size: Int) {
        self.selection = selection
        self.size = size
        nextStart = selection.first?.lowerBound
    }

    /// Schneidet die Rasterzelle an beiden Auswahlgrenzen, auch bei Paketgröße Int.max.
    static func package(at edge: Edge, within range: ClosedRange<Edge>, size: Int) -> ClosedRange<Edge> {
        let start = edge - (edge - 1) % size
        let end = start + Swift.min(size - 1, range.upperBound - start)
        return Swift.max(start, range.lowerBound)...end
    }

    /// Nächstes Stück oder nil am Ende der Auswahl.
    mutating func next() -> ClosedRange<Edge>? {
        guard index < selection.count, let start = nextStart else { return nil }
        let upper = selection[index].upperBound
        let end = Self.package(at: start, within: selection[index], size: size).upperBound
        if end < upper {
            nextStart = end + 1
        } else {
            index += 1
            nextStart = index < selection.count ? selection[index].lowerBound : nil
        }
        return start...end
    }
}
