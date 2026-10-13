//
//  EuclidParameters.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//

/// Ein gültiges Parameterpaar für Euklids Tripel-Formel mit `m > n ≥ 1`.
public struct EuclidParameters: Hashable, Sendable {
    /// Der größere Parameter.
    public let m: Int
    /// Der kleinere, positive Parameter.
    public let n: Int

    /// Erstellt ein Parameterpaar für Euklids Formel.
    /// - Parameters:
    ///   - m: Der größere Parameter.
    ///   - n: Der kleinere, positive Parameter.
    /// - Precondition: `m > n` und `n >= 1`.
    public init(m: Int, n: Int) {
        precondition(m > n && n >= 1, "Ungültige Euclid-Parameter: m>n>=1 erforderlich")
        self.m = m
        self.n = n
    }

    /// Gibt an, ob die Parameter teilerfremd sind und unterschiedliche Parität besitzen.
    public var isPrimitiveCondition: Bool {
        gcd(m, n) == 1 && ((m ^ n) & 1) == 1
    }

    /// Erzeugt das zugehörige pythagoräische Tripel nach Euklids Formel.
    /// - Parameter scale: Positiver Skalierungsfaktor für alle drei Seiten.
    /// - Returns: Das aus `m`, `n` und `scale` berechnete Tripel.
    /// - Precondition: `scale` ist größer als null und die Berechnung läuft nicht über.
    public func triplet(scale: Int = 1) -> Triplet {
        precondition(scale > 0, "Der Skalierungsfaktor muss positiv sein")
        let m2 = m * m
        let n2 = n * n
        return Triplet(
            a: (m2 - n2) * scale,
            b: (2 * m * n) * scale,
            c: (m2 + n2) * scale
        )
    }
}
