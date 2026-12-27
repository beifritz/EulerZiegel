/// Namensraum des Verfahrens Brute Force: Suchwege, Filterregeln und Optionen (`BruteForce.DirectSearch`, `BruteForce.Options`, …).
enum BruteForce {}

extension BruteForce {
    /// Paritätsachse der Brute-Force-Filter als Typ.
    ///
    /// Als Typ statt Laufzeitschalter, damit die innerste Schleife je Variante
    /// getrennt spezialisiert wird und die Abfrage dort entfällt.
    protocol ParityRule {
        /// Ob zwei ungerade Kanten übersprungen werden; steuert auch die Schrittweite der Direktsuche.
        static var skipsOddPairs: Bool { get }
    }
}

extension BruteForce.ParityRule {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Filter und zwei ungeraden Kanten.
    @inline(__always) static func allows(_ a: Edge, _ b: Edge) -> Bool {
        !skipsOddPairs || a & 1 == 0 || b & 1 == 0
    }
}

extension BruteForce {
    /// Residuenachse der Brute-Force-Filter als Typ.
    protocol ResidueRule {
        /// Ob unmögliche Quadratreste modulo 16 verworfen werden.
        static var checksResidues: Bool { get }
    }
}

extension BruteForce.ResidueRule {
    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Filter und unmöglichem Rest modulo 16.
    @inline(__always) static func allows(_ value: SquareSum) -> Bool {
        guard checksResidues else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}

extension BruteForce {
    /// Paritätsfilter aus.
    enum AnyParity: BruteForce.ParityRule { static let skipsOddPairs = false }
}
extension BruteForce {
    /// Paritätsfilter an: zwei ungerade Kanten verwerfen.
    enum NoOddPairs: BruteForce.ParityRule { static let skipsOddPairs = true }
}
extension BruteForce {
    /// Residuenfilter aus.
    enum AnyResidue: BruteForce.ResidueRule { static let checksResidues = false }
}
extension BruteForce {
    /// Residuenfilter an: Reste modulo 16 außer 0, 1, 4, 9 verwerfen.
    enum SquareResidues: BruteForce.ResidueRule { static let checksResidues = true }
}

extension BruteForce {
    /// Bestimmt die erste Partnerkante vor der Schleife.
    protocol LowerBoundRule {
        static func start(of a: Edge, minimum: Edge) -> Edge
    }
}

extension BruteForce {
    enum ProfileMinimum: BruteForce.LowerBoundRule {
        @inline(__always) static func start(of a: Edge, minimum: Edge) -> Edge { minimum }
    }
}

extension BruteForce {
    enum DynamicLowerBound: BruteForce.LowerBoundRule {
        @inline(__always) static func start(of a: Edge, minimum: Edge) -> Edge {
            firstPartner(of: a, minimum: minimum)
        }
    }
}

#if compiler(>=6.2)
/// Basis von `BruteForce.Filter`: `EulerCore.CombinationFates` fängt den Filtertyp in einer
/// `@Sendable`-Closure ein.
typealias BruteForceFilterMetatype = SendableMetatype
#else
/// Basis von `BruteForce.Filter` für Swift 6.1 (Xcode 16), das `SendableMetatype` noch nicht kennt.
protocol BruteForceFilterMetatype {}
#endif

extension BruteForce {
    /// Drei unabhängige Achsen ergeben acht statisch spezialisierte Varianten.
    protocol Filter: BruteForceFilterMetatype {
        associatedtype Bound: BruteForce.LowerBoundRule
        associatedtype Parity: BruteForce.ParityRule
        associatedtype Residue: BruteForce.ResidueRule
    }
}

extension BruteForce {
    enum CombinedFilter<B: BruteForce.LowerBoundRule, P: BruteForce.ParityRule, R: BruteForce.ResidueRule>: BruteForce.Filter {
        typealias Bound = B
        typealias Parity = P
        typealias Residue = R
    }
}

/// Zählt die übersprungenen Partner vor der Parität, ohne sie einzeln zu besuchen.
/// - Parameters:
///   - skipped: Übersprungene Partner.
///   - combinations: Damit verworfene Kantenkombinationen.
///   - hooks: Add-ons des Bereichs.
@inline(__always)
func countLowerBoundSkips<H: SearchHooks>(_ skipped: Int, combinations: Int, hooks: H) {
    guard skipped > 0 else { return }
    hooks.countFilter(.candidate, times: skipped)
    hooks.countFilter(.lowerBoundRejected, times: skipped)
    hooks.countCombinations(.lowerBound, combinations)
}

extension BruteForce {
    /// Arbeit, die je Filtertyp getrennt spezialisiert wird.
    ///
    /// Ein geöffnetes Existential (`any BruteForce.Filter.Type`) würde nur die
    /// unspezialisierte generische Funktion aufrufen. Die Verzweigung in
    /// `BruteForce.Options.withFilter` ruft dagegen jeden Typ statisch auf.
    protocol FilterWork {
        associatedtype Result
        /// Führt die Arbeit mit einem festen Filtertyp aus.
        /// - Parameter filter: Filtertyp.
        /// - Returns: Ergebnis der Arbeit.
        /// - Throws: Fehler der Arbeit, z. B. `CancellationError`.
        func run<F: BruteForce.Filter>(_ filter: F.Type) throws -> Result
    }
}

extension BruteForce {
    /// Optionsachsen der Brute Force.
    enum Options {
        static let lowerBound = EulerCore.OptionAxis(key: "lowerBound", values: ["off", "on"], defaultValue: "off",
                                                      summary: "Dynamische Unterkante für ganzzahlige Flächendiagonalen")
        static let parity = EulerCore.OptionAxis(key: "parity", values: ["off", "on"], defaultValue: "off",
                                                  summary: "Zwei ungerade Kanten überspringen")
        static let residues = EulerCore.OptionAxis(key: "residues", values: ["off", "on"], defaultValue: "off",
                                                    summary: "Unmögliche Quadratreste modulo 16 verwerfen")
        static let axes = [lowerBound, parity, residues]
    }
}

extension BruteForce.Options {
    /// Wählt den Filtertyp zu den Optionen; einzige Verzweigung dieser Achsen.
    /// - Parameters:
    ///   - options: Optionen; fehlende Achsen gelten als `off`.
    ///   - work: Je Filtertyp spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    @inline(__always) static func withFilter<W: BruteForce.FilterWork>(_ options: EulerCore.Options, _ work: W) throws -> W.Result {
        if options[lowerBound.key] == "on" {
            return try withBound(BruteForce.DynamicLowerBound.self, options, work)
        }
        return try withBound(BruteForce.ProfileMinimum.self, options, work)
    }

    private static func withBound<B: BruteForce.LowerBoundRule, W: BruteForce.FilterWork>(
        _ bound: B.Type, _ options: EulerCore.Options, _ work: W
    ) throws -> W.Result {
        switch (options[parity.key] == "on", options[residues.key] == "on") {
        case (false, false): try work.run(BruteForce.CombinedFilter<B, BruteForce.AnyParity, BruteForce.AnyResidue>.self)
        case (true, false): try work.run(BruteForce.CombinedFilter<B, BruteForce.NoOddPairs, BruteForce.AnyResidue>.self)
        case (false, true): try work.run(BruteForce.CombinedFilter<B, BruteForce.AnyParity, BruteForce.SquareResidues>.self)
        case (true, true): try work.run(BruteForce.CombinedFilter<B, BruteForce.NoOddPairs, BruteForce.SquareResidues>.self)
        }
    }
}

extension EulerCore.FilterGroup {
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
