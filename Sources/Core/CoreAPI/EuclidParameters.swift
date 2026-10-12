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
}
