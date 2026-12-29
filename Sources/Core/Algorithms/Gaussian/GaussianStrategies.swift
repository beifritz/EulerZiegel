import Foundation

/// Namensraum des Verfahrens Gauß: Suchwege, Strategien und Optionen (`Gaussian.DirectSearch`, `Gaussian.HalfMasks`, …).
enum Gaussian {}

extension Gaussian {
    /// Maskenachse der Gauß-Partnererzeugung als Typ.
    protocol MaskRule {
        /// Ob nur eine Maske je Komplementpaar besucht wird;
        /// sonst alle `2^parts` Masken mit Prüfung `smaller < larger`.
        static var halvesMasks: Bool { get }
    }
}

extension Gaussian {
    /// Eine Maske je Komplementpaar (Standard, Option `masks=half`).
    enum HalfMasks: Gaussian.MaskRule { static let halvesMasks = true }
}
extension Gaussian {
    /// Alle Masken, die Hälfte wird verworfen (Option `masks=all`, zum Vergleich).
    enum AllMasks: Gaussian.MaskRule { static let halvesMasks = false }
}

extension Gaussian {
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
}

extension Gaussian {
    /// Segmentiertes Sieb je Block (Standard).
    struct SieveFactors: Gaussian.FactorSource {
        static let needsPrimes = true
        private let sieve: SegmentedFactorSieve

        init(block: ClosedRange<Edge>, primes: [Int]) {
            sieve = SegmentedFactorSieve(range: block, primes: primes)
        }

        @inline(__always) func factors(of a: Edge) -> ArraySlice<PrimePower> {
            sieve.factors(of: a)
        }
    }
}

extension Gaussian {
    /// Probedivision je Kante; Referenz und Vergleich zum Sieb.
    struct TrialFactors: Gaussian.FactorSource {
        static let needsPrimes = false

        init(block: ClosedRange<Edge>, primes: [Int]) {}

        @inline(__always) func factors(of a: Edge) -> [PrimePower] {
            SegmentedFactorSieve.trialFactors(of: a)
        }
    }
}

extension Gaussian {
    /// Kombination beider Gauß-Achsen; die Varianten entstehen generisch.
    protocol Strategy {
        associatedtype Masks: Gaussian.MaskRule
        associatedtype Factors: Gaussian.FactorSource
    }
}

extension Gaussian {
    /// Kombiniert eine Masken- und eine Zerlegungsregel.
    enum CombinedStrategy<M: Gaussian.MaskRule, F: Gaussian.FactorSource>: Gaussian.Strategy {
        typealias Masks = M
        typealias Factors = F
    }
}

extension Gaussian {
    /// Arbeit, die je Gauß-Strategie getrennt spezialisiert wird.
    protocol StrategyWork {
        associatedtype Result
        /// Führt die Arbeit mit einer festen Strategie aus.
        /// - Parameter strategy: Strategietyp.
        /// - Returns: Ergebnis der Arbeit.
        /// - Throws: Fehler der Arbeit, z. B. `CancellationError`.
        func run<S: Gaussian.Strategy>(_ strategy: S.Type) throws -> Result
    }
}

extension Gaussian {
    /// Optionsachsen von Gauß.
    enum Options {
        static let masks = EulerCore.OptionAxis(key: "masks", values: ["half", "all"], defaultValue: "half",
                                                 summary: "Masken der unitären Zerlegung: eine je Komplementpaar oder alle")
        static let factors = EulerCore.OptionAxis(key: "factors", values: ["sieve", "trial"], defaultValue: "sieve",
                                                   summary: "Primfaktoren aus segmentiertem Sieb oder per Probedivision")
        static let axes = [masks, factors]
    }
}

extension EulerCore.Configuration {
    /// Wählt die Gauß-Strategie zu den Optionen; je Achse eine Verzweigung, Aufrufe statisch je Typ.
    /// - Parameter work: Je Strategie spezialisierte Arbeit.
    /// - Returns: Ergebnis der Arbeit.
    /// - Throws: Fehler der Arbeit.
    @inline(__always) func withGaussianStrategy<W: Gaussian.StrategyWork>(_ work: W) throws -> W.Result {
        switch option(Gaussian.Options.masks) {
        case "half": try withFactors(work, masks: Gaussian.HalfMasks.self)
        case "all": try withFactors(work, masks: Gaussian.AllMasks.self)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem masks=\(value)")
        }
    }

    @inline(__always) private func withFactors<W: Gaussian.StrategyWork, M: Gaussian.MaskRule>(_ work: W, masks: M.Type) throws -> W.Result {
        switch option(Gaussian.Options.factors) {
        case "sieve": try work.run(Gaussian.CombinedStrategy<M, Gaussian.SieveFactors>.self)
        case "trial": try work.run(Gaussian.CombinedStrategy<M, Gaussian.TrialFactors>.self)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem factors=\(value)")
        }
    }
}
