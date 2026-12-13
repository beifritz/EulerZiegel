/// Maskenachse der Gauß-Partnererzeugung als Typ.
protocol GaussianMaskRule {
    /// Ob nur eine Maske je Komplementpaar besucht wird (`gauss-bounds`);
    /// sonst alle `2^parts` Masken mit Prüfung `smaller < larger`.
    static var halvesMasks: Bool { get }
}

/// Eine Maske je Komplementpaar (Standard seit `9497e8e`).
enum HalfMasks: GaussianMaskRule { static let halvesMasks = true }
/// Alle Masken; Stand vor `gauss-bounds`, zum Vergleich.
enum AllMasks: GaussianMaskRule { static let halvesMasks = false }

/// Zerlegungsachse: Quelle der Primfaktoren je Kante.
protocol GaussianFactorSource {
    associatedtype Factors: Collection<PrimePower>
    /// Ob die Quelle die Siebprimzahlen bis `√upperBound` braucht.
    static var needsPrimes: Bool { get }
    /// Bereitet einen Block größter Kanten vor.
    /// - Parameters:
    ///   - block: Kanten des Blocks.
    ///   - primes: Siebprimzahlen; leer, wenn `needsPrimes` false ist.
    init(block: ClosedRange<Edge>, primes: [Int])
    /// Vollständige, aufsteigende Primfaktorzerlegung einer Kante des Blocks.
    /// - Parameter a: Kante im Block.
    /// - Returns: Primzahlpotenzen von `a`.
    func factors(of a: Edge) -> Factors
}

/// Segmentiertes Sieb je Block (Standard).
struct SieveFactors: GaussianFactorSource {
    static let needsPrimes = true
    private let sieve: GaussianFactorSieve

    init(block: ClosedRange<Edge>, primes: [Int]) {
        sieve = GaussianFactorSieve(range: block, primes: primes)
    }

    @inline(__always) func factors(of a: Edge) -> ArraySlice<PrimePower> {
        sieve.factors(of: a)
    }
}

/// Probedivision je Kante; Referenz und Vergleich zum Sieb.
struct TrialFactors: GaussianFactorSource {
    static let needsPrimes = false

    init(block: ClosedRange<Edge>, primes: [Int]) {}

    @inline(__always) func factors(of a: Edge) -> [PrimePower] {
        GaussianFactorSieve.trialFactors(of: a)
    }
}

/// Kombination beider Gauß-Achsen; die Varianten entstehen generisch.
protocol GaussianStrategy {
    associatedtype Masks: GaussianMaskRule
    associatedtype Factors: GaussianFactorSource
}

/// Kombiniert eine Masken- und eine Zerlegungsregel.
enum CombinedGaussian<M: GaussianMaskRule, F: GaussianFactorSource>: GaussianStrategy {
    typealias Masks = M
    typealias Factors = F
}

/// Arbeit, die je Gauß-Strategie getrennt spezialisiert wird.
protocol GaussianStrategyWork {
    associatedtype Result
    /// Führt die Arbeit mit einer festen Strategie aus.
    /// - Parameter strategy: Strategietyp.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit, z. B. `CancellationError`.
    func run<S: GaussianStrategy>(_ strategy: S.Type) throws -> Result
}

/// Optionsachsen von Gauß.
enum GaussianOptions {
    static let masks = BrickSearchOptionAxis(key: "masks", values: ["half", "all"], defaultValue: "half",
                                             summary: "Masken der unitären Zerlegung: eine je Komplementpaar oder alle")
    static let factors = BrickSearchOptionAxis(key: "factors", values: ["sieve", "trial"], defaultValue: "sieve",
                                               summary: "Primfaktoren aus segmentiertem Sieb oder per Probedivision")
    static let axes = [masks, factors]
}

extension BrickSearchConfiguration {
    /// Wählt die Gauß-Strategie zu den Optionen; je Achse eine Verzweigung, Aufrufe statisch je Typ.
    /// - Parameter work: Je Strategie spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    @inline(__always) func withGaussianStrategy<W: GaussianStrategyWork>(_ work: W) throws -> W.Result {
        option(GaussianOptions.masks) == "half"
            ? try withFactors(work, masks: HalfMasks.self)
            : try withFactors(work, masks: AllMasks.self)
    }

    @inline(__always) private func withFactors<W: GaussianStrategyWork, M: GaussianMaskRule>(_ work: W, masks: M.Type) throws -> W.Result {
        option(GaussianOptions.factors) == "sieve"
            ? try work.run(CombinedGaussian<M, SieveFactors>.self)
            : try work.run(CombinedGaussian<M, TrialFactors>.self)
    }
}
