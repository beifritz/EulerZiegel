//
//  Math
//

/// Primzahlpotenz `prime^exponent` einer Zerlegung.
struct PrimePower: Hashable, Sendable {
    /// Primzahl.
    let prime: Int
    /// Positiver Exponent.
    let exponent: Int
}

/// Segmentiertes Sieb mit vollständiger Primfaktorzerlegung aller Werte eines Bereichs.
///
/// Für jede Primzahl `p ≤ √hi` werden die Vielfachen im Bereich durchlaufen und `p`
/// herausgeteilt; ein verbleibender Rest größer 1 ist ein Primfaktor über `√hi`.
/// Die Faktoren liegen flach in festen Feldern je Wert und sind aufsteigend sortiert.
struct SegmentedFactorSieve {
    /// Höchstzahl verschiedener Primfaktoren: 2·3·…·29 = 6.469.693.230 übersteigt den Wertebereich.
    static let maximumDistinctPrimes = 9

    private let lowerBound: Edge
    private var powers: [PrimePower]
    private var counts: [UInt8]

    /// Zerlegt alle Werte eines Bereichs.
    /// - Parameters:
    ///   - range: Positiver Bereich mit Obergrenze unter 6.469.693.230.
    ///   - primes: Aufsteigende Primzahlen, mindestens alle bis `√range.upperBound`.
    init(range: ClosedRange<Edge>, primes: [Int]) {
        precondition(range.lowerBound >= 1 && range.upperBound < 6_469_693_230)
        let slots = Self.maximumDistinctPrimes
        let count = range.count
        lowerBound = range.lowerBound
        powers = Array(repeating: PrimePower(prime: 0, exponent: 0), count: count * slots)
        counts = Array(repeating: 0, count: count)
        var rest = Array(range)
        for p in primes {
            guard p <= range.upperBound / p else { break }
            var index = (range.lowerBound + p - 1) / p * p - range.lowerBound
            while index < count {
                var exponent = 0
                repeat {
                    rest[index] /= p
                    exponent += 1
                } while rest[index] % p == 0
                powers[index * slots + Int(counts[index])] = PrimePower(prime: p, exponent: exponent)
                counts[index] += 1
                index += p
            }
        }
        for index in 0..<count where rest[index] > 1 {
            powers[index * slots + Int(counts[index])] = PrimePower(prime: rest[index], exponent: 1)
            counts[index] += 1
        }
    }

    /// Primfaktorzerlegung eines Werts aus dem Bereich.
    /// - Parameter value: Wert innerhalb des gesiebten Bereichs.
    /// - Returns: Aufsteigende Primzahlpotenzen; leer für 1.
    func factors(of value: Edge) -> ArraySlice<PrimePower> {
        let index = value - lowerBound
        let start = index * Self.maximumDistinctPrimes
        return powers[start..<(start + Int(counts[index]))]
    }

    /// Primzahlen per Sieb des Eratosthenes.
    /// - Parameter limit: Obergrenze.
    /// - Returns: Aufsteigende Primzahlen bis einschließlich `limit`.
    static func primes(upTo limit: Int) -> [Int] {
        guard limit >= 2 else { return [] }
        var isComposite = [Bool](repeating: false, count: limit + 1)
        var result: [Int] = []
        for n in 2...limit where !isComposite[n] {
            result.append(n)
            var multiple = n * n
            while multiple <= limit {
                isComposite[multiple] = true
                multiple += n
            }
        }
        return result
    }

    /// Zerlegung per Probedivision als einfache Referenz.
    /// - Parameter value: Positiver Wert.
    /// - Returns: Aufsteigende Primzahlpotenzen; leer für 1.
    static func trialFactors(of value: Int) -> [PrimePower] {
        var result: [PrimePower] = []
        var rest = value
        var p = 2
        while p <= rest / p {
            if rest % p == 0 {
                var exponent = 0
                while rest % p == 0 {
                    rest /= p
                    exponent += 1
                }
                result.append(PrimePower(prime: p, exponent: exponent))
            }
            p += 1
        }
        if rest > 1 { result.append(PrimePower(prime: rest, exponent: 1)) }
        return result
    }
}
