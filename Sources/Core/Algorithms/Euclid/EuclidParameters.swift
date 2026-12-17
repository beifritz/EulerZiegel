//
//  Euclid.Parameters.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

extension Euclid {
    /// Ein gültiges Parameterpaar für Euklids Tripel-Formel mit `m > n ≥ 1`.
    struct Parameters: Sendable {
        /// Obere m-Grenze für Tripel, deren Katheten höchstens `maxEdge` sind.
        /// Aus Hypotenuse `m² + n²` und beiden Kathetengrenzen folgt `m⁴ ≤ 2 * maxEdge²`.
        /// - Parameter maxEdge: Positive Kante innerhalb `EulerCore.maximumEdge`.
        /// - Returns: Abgerundete vierte Wurzel von `2 * maxEdge²`.
        static func maximumM(maxEdge: Edge) -> Int {
            Int(integerSquareRoot(integerSquareRoot(2 * SquareSum(maxEdge) * SquareSum(maxEdge))))
        }

        /// Der größere Parameter.
        let m: Int
        /// Der kleinere, positive Parameter.
        let n: Int

        /// Erstellt ein Parameterpaar für Euklids Formel.
        /// - Parameters:
        ///   - m: Der größere Parameter.
        ///   - n: Der kleinere, positive Parameter.
        /// - Precondition: `m > n` und `n >= 1`.
        init(m: Int, n: Int) {
            assert(
                m > n && n >= 1,
                "Ungültige Euclid-Parameter: m>n>=1 erforderlich"
            )
            self.m = m
            self.n = n
        }

        /// Gibt an, ob die Parameter teilerfremd sind und unterschiedliche Parität besitzen.
        var isPrimitiveCondition: Bool {
            ((m ^ n) & 1) == 1 && gcd(m, n) == 1
        }

        /// Erzeugt das zugehörige Kathetenpaar nach Euklids Formel.
        /// - Returns: Das aus `m` und `n` berechnete Paar.
        /// - Precondition: Die Berechnung läuft nicht über.
        func legPair() -> LegPair {
            let m2 = m * m
            let n2 = n * n
            return LegPair(
                high: m2 - n2,
                low: 2 * m * n
            )
        }
    }
}
