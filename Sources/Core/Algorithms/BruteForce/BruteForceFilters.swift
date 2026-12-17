/// Paritätsachse der Brute-Force-Filter als Typ.
///
/// Als Typ statt Laufzeitschalter, damit die innerste Schleife je Variante
/// getrennt spezialisiert wird und die Abfrage dort entfällt.
protocol ParityRule {
    /// Ob zwei ungerade Kanten übersprungen werden; steuert auch die Schrittweite der Direktsuche.
    static var skipsOddPairs: Bool { get }
}

extension ParityRule {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Filter und zwei ungeraden Kanten.
    @inline(__always) static func allows(_ a: Edge, _ b: Edge) -> Bool {
        !skipsOddPairs || a & 1 == 0 || b & 1 == 0
    }
}

/// Residuenachse der Brute-Force-Filter als Typ.
protocol ResidueRule {
    /// Ob unmögliche Quadratreste modulo 16 verworfen werden.
    static var checksResidues: Bool { get }
}

extension ResidueRule {
    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Filter und unmöglichem Rest modulo 16.
    @inline(__always) static func allows(_ value: SquareSum) -> Bool {
        guard checksResidues else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}

/// Paritätsfilter aus.
enum AnyParity: ParityRule { static let skipsOddPairs = false }
/// Paritätsfilter an: zwei ungerade Kanten verwerfen.
enum NoOddPairs: ParityRule { static let skipsOddPairs = true }
/// Residuenfilter aus.
enum AnyResidue: ResidueRule { static let checksResidues = false }
/// Residuenfilter an: Reste modulo 16 außer 0, 1, 4, 9 verwerfen.
enum SquareResidues: ResidueRule { static let checksResidues = true }

/// Bestimmt die erste Partnerkante vor der Schleife.
protocol LowerBoundRule {
    static func start(of a: Edge, minimum: Edge) -> Edge
}

enum ProfileMinimum: LowerBoundRule {
    @inline(__always) static func start(of a: Edge, minimum: Edge) -> Edge { minimum }
}

enum DynamicLowerBound: LowerBoundRule {
    @inline(__always) static func start(of a: Edge, minimum: Edge) -> Edge {
        firstPartner(of: a, minimum: minimum)
    }
}

/// Drei unabhängige Achsen ergeben acht statisch spezialisierte Varianten.
protocol BruteForceFilter {
    associatedtype Bound: LowerBoundRule
    associatedtype Parity: ParityRule
    associatedtype Residue: ResidueRule
}

enum CombinedFilter<B: LowerBoundRule, P: ParityRule, R: ResidueRule>: BruteForceFilter {
    typealias Bound = B
    typealias Parity = P
    typealias Residue = R
}

/// Zählt die übersprungenen Partner vor der Parität, ohne sie einzeln zu besuchen.
@inline(__always)
func countLowerBoundSkips<H: SearchHooks>(_ skipped: Int, hooks: H) {
    guard skipped > 0 else { return }
    hooks.countFilter(.candidate, times: skipped)
    hooks.countFilter(.lowerBoundRejected, times: skipped)
}

/// Arbeit, die je Filtertyp getrennt spezialisiert wird.
///
/// Ein geöffnetes Existential (`any BruteForceFilter.Type`) würde nur die
/// unspezialisierte generische Funktion aufrufen. Die Verzweigung in
/// `BruteForceOptions.withFilter` ruft dagegen jeden Typ statisch auf.
protocol BruteForceFilterWork {
    associatedtype Result
    /// Führt die Arbeit mit einem festen Filtertyp aus.
    /// - Parameter filter: Filtertyp.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit, z. B. `CancellationError`.
    func run<F: BruteForceFilter>(_ filter: F.Type) throws -> Result
}

/// Optionsachsen der Brute Force.
enum BruteForceOptions {
    static let lowerBound = BrickSearch.OptionAxis(key: "lowerBound", values: ["off", "on"], defaultValue: "on",
                                                  summary: "Dynamische Unterkante für ganzzahlige Flächendiagonalen")
    static let parity = BrickSearch.OptionAxis(key: "parity", values: ["off", "on"], defaultValue: "off",
                                              summary: "Zwei ungerade Kanten überspringen")
    static let residues = BrickSearch.OptionAxis(key: "residues", values: ["off", "on"], defaultValue: "off",
                                                summary: "Unmögliche Quadratreste modulo 16 verwerfen")
    static let axes = [lowerBound, parity, residues]
}

extension BruteForceOptions {
    /// Wählt den Filtertyp zu den Optionen; einzige Verzweigung dieser Achsen.
    /// - Parameters:
    ///   - options: Optionen; fehlende Achsen gelten als `off`.
    ///   - work: Je Filtertyp spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    @inline(__always) static func withFilter<W: BruteForceFilterWork>(_ options: BrickSearch.Options, _ work: W) throws -> W.Result {
        if options[lowerBound.key] == "off" {
            return try withBound(ProfileMinimum.self, options, work)
        }
        return try withBound(DynamicLowerBound.self, options, work)
    }

    private static func withBound<B: LowerBoundRule, W: BruteForceFilterWork>(
        _ bound: B.Type, _ options: BrickSearch.Options, _ work: W
    ) throws -> W.Result {
        switch (options[parity.key] == "on", options[residues.key] == "on") {
        case (false, false): try work.run(CombinedFilter<B, AnyParity, AnyResidue>.self)
        case (true, false): try work.run(CombinedFilter<B, NoOddPairs, AnyResidue>.self)
        case (false, true): try work.run(CombinedFilter<B, AnyParity, SquareResidues>.self)
        case (true, true): try work.run(CombinedFilter<B, NoOddPairs, SquareResidues>.self)
        }
    }
}

extension BrickSearch.FilterGroup {
    /// Treffer sind hier ganzzahlige Flächendiagonalen.
    static let bruteForce = Self(title: nil, counters: [
        .init("Kandidaten", \.candidates, progress: true),
        .init("Unterkante", \.lowerBoundRejected, shareOf: [\.candidates]),
        .init("Parität", \.parityRejected, shareOf: [\.candidates]),
        .init("Residuen", \.residueRejected, shareOf: [\.candidates]),
        .init("Quadratprüfungen", \.squareChecks, shareOf: [\.candidates]),
        .init("Treffer", \.hits, progress: true)
    ])
}

/// Da die Diagonale mindestens a + 1 ist, muss der Partner im Quadrat größer
/// als 2a sein. Der Start bei a kennzeichnet ein leeres Intervall.
/// - Parameters:
///   - a: Größte Kante.
///   - minimum: Vertragliche Untergrenze aller Kanten.
/// - Returns: Erste zulässige Schleifenposition, höchstens a.
@inline(__always)
func firstPartner(of a: Edge, minimum: Edge) -> Edge {
    min(a, max(minimum, Int(integerSquareRoot(UInt64(2 * a))) + 1))
}
