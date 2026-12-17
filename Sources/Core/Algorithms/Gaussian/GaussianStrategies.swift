/// Maskenachse der Gauß-Partnererzeugung als Typ.
protocol GaussianMaskRule {
    /// Ob nur eine Maske je Komplementpaar besucht wird;
    /// sonst alle `2^parts` Masken mit Prüfung `smaller < larger`.
    static var halvesMasks: Bool { get }
}

/// Eine Maske je Komplementpaar (Standard, Option `masks=half`).
enum HalfMasks: GaussianMaskRule { static let halvesMasks = true }
/// Alle Masken, die Hälfte wird verworfen (Option `masks=all`, zum Vergleich).
enum AllMasks: GaussianMaskRule { static let halvesMasks = false }

/// Zerlegungsachse: Quelle der Primfaktoren je Kante.
protocol FactorSource {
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
struct SieveFactors: FactorSource {
    static let needsPrimes = true
    private let sieve: SegmentedFactorSieve

    init(block: ClosedRange<Edge>, primes: [Int]) {
        sieve = SegmentedFactorSieve(range: block, primes: primes)
    }

    @inline(__always) func factors(of a: Edge) -> ArraySlice<PrimePower> {
        sieve.factors(of: a)
    }
}

/// Probedivision je Kante; Referenz und Vergleich zum Sieb.
struct TrialFactors: FactorSource {
    static let needsPrimes = false

    init(block: ClosedRange<Edge>, primes: [Int]) {}

    @inline(__always) func factors(of a: Edge) -> [PrimePower] {
        SegmentedFactorSieve.trialFactors(of: a)
    }
}

/// Kombination beider Gauß-Achsen; die Varianten entstehen generisch.
protocol GaussianStrategy {
    associatedtype Masks: GaussianMaskRule
    associatedtype Factors: FactorSource
}

/// Kombiniert eine Masken- und eine Zerlegungsregel.
enum CombinedGaussian<M: GaussianMaskRule, F: FactorSource>: GaussianStrategy {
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
    static let masks = BrickSearch.OptionAxis(key: "masks", values: ["half", "all"], defaultValue: "half",
                                             summary: "Masken der unitären Zerlegung: eine je Komplementpaar oder alle")
    static let factors = BrickSearch.OptionAxis(key: "factors", values: ["sieve", "trial"], defaultValue: "sieve",
                                               summary: "Primfaktoren aus segmentiertem Sieb oder per Probedivision")
    static let axes = [masks, factors]
}

extension BrickSearch.Configuration {
    /// Wählt die Gauß-Strategie zu den Optionen; je Achse eine Verzweigung, Aufrufe statisch je Typ.
    /// - Parameter work: Je Strategie spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    @inline(__always) func withGaussianStrategy<W: GaussianStrategyWork>(_ work: W) throws -> W.Result {
        switch option(GaussianOptions.masks) {
        case "half": try withFactors(work, masks: HalfMasks.self)
        case "all": try withFactors(work, masks: AllMasks.self)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem masks=\(value)")
        }
    }

    @inline(__always) private func withFactors<W: GaussianStrategyWork, M: GaussianMaskRule>(_ work: W, masks: M.Type) throws -> W.Result {
        switch option(GaussianOptions.factors) {
        case "sieve": try work.run(CombinedGaussian<M, SieveFactors>.self)
        case "trial": try work.run(CombinedGaussian<M, TrialFactors>.self)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem factors=\(value)")
        }
    }
}
