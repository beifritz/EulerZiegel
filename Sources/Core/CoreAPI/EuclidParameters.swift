//
//  EuclidParameters.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//

/// Parameterwert für Euklids Tripel-Formel (m > n ≥ 1, gcd(m,n) == 1, unterschiedliche Parität empfohlen).
public struct EuclidParameters: Hashable, Sendable {
    public let m: Int
    public let n: Int

    /// Erstellt gültige Parameter. Wirft bei ungültigen Werten einen Fehler.
    public init(m: Int, n: Int) {
        precondition(m > n && n >= 1, "Ungültige Euclid-Parameter: m>n>=1 erforderlich")
        self.m = m
        self.n = n
    }

    /// Prüft die klassische Primtivitäts-Bedingung (ggT==1 und unterschiedliche Parität).
    public var isPrimitiveCondition: Bool {
        gcd(m, n) == 1 && ((m ^ n) & 1) == 1
    }

    /// Erzeugt das zugehörige pythagoräische Tripel nach Euklids Formel.
    /// - Parameter scale: Positiver Skalierungsfaktor für alle drei Seiten.
    /// - Returns: Das aus `m`, `n` und `scale` berechnete Tripel.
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
