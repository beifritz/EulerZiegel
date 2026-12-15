//
//  Brick.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  API
//
//  Wertetyp für Eulersche Backsteine mit kanonischer Kantenordnung.

import Foundation

/// Ein Euler-Ziegel in kanonischer, absteigender Kantenreihenfolge.
///
/// Der öffentliche Initializer prüft Kanten und Flächendiagonalen.
public struct Brick: Comparable, Hashable, Sendable, CustomStringConvertible {
    /// Die größte Kante.
    public private(set) var a: Edge
    /// Die mittlere Kante.
    public private(set) var b: Edge
    /// Die kleinste Kante.
    public private(set) var c: Edge

    /// Prüft die Flächen und ordnet die Kanten absteigend.
    /// - Parameters:
    ///   - a: Erste Kante.
    ///   - b: Zweite Kante.
    ///   - c: Dritte Kante.
    /// - Returns: Ein gültiger Euler-Ziegel oder `nil`.
    public init?(a: Edge, b: Edge, c: Edge) {
        guard Triplet(a, b) != nil, Triplet(a, c) != nil, Triplet(b, c) != nil else { return nil }
        self.init(uncheckedA: a, b: b, c: c)
    }

    /// Übernimmt Kanten, deren drei Flächendiagonalen bereits geprüft wurden.
    /// - Precondition: Positive Kanten bis `EulerCore.maximumEdge` mit ganzzahligen Flächendiagonalen.
    init(uncheckedA a: Edge, b: Edge, c: Edge) {
        var x = a
        var y = b
        var z = c
        if y > x { swap(&x, &y) }
        if z > x { swap(&x, &z) }
        if z > y { swap(&y, &z) }
        self.a = x
        self.b = y
        self.c = z
    }

    /// Übernimmt ein geprüftes Kathetenpaar und eine dritte Kante.
    /// - Parameters:
    ///   - pair: Kathetenpaar mit ganzzahliger Flächendiagonale.
    ///   - c: Dritte Kante, deren Diagonalen mit beiden Katheten geprüft wurden.
    /// - Precondition: Wie bei `init(uncheckedA:b:c:)`.
    init(uncheckedPair pair: LegPair, c: Side) {
        self.init(uncheckedA: pair.high.value, b: pair.low.value, c: c.value)
    }

    /// Ob positive Kanten keinen gemeinsamen Skalierungsfaktor größer als 1 haben.
    public var isPrimitive: Bool {
        guard c > 0 else { return false }
        return gcd(gcd(a, b), c) == 1
    }

    /// Vielfache `k · (a, b, c)` für `k = 1, 2, …`, solange die größte Kante höchstens
    /// `maxEdge` ist. Die Suche meldet nur primitive Ziegel; alle Ziegel bis `maxEdge`
    /// sind die Vielfachen der primitiven bis `maxEdge`.
    /// - Parameter maxEdge: Obergrenze der größten Kante.
    /// - Returns: Vielfache aufsteigend nach `k`; leer, wenn `a > maxEdge`.
    public func multiples(upTo maxEdge: Edge) -> [Brick] {
        guard a > 0, a <= maxEdge else { return [] }
        return (1...(maxEdge / a)).map { Brick(uncheckedA: a * $0, b: b * $0, c: c * $0) }
    }

    /// Exaktes Kantenprodukt für gültige Ziegel innerhalb der Suchgrenze.
    public var volume: Decimal { Decimal(a) * Decimal(b) * Decimal(c) }

    /// Die drei Flächentripel in der Reihenfolge AB, AC, BC.
    public var triplets: [Triplet] {
        guard let ab = Triplet(a, b), let ac = Triplet(a, c), let bc = Triplet(b, c) else {
            preconditionFailure("Brick enthält ungültige Flächen")
        }
        return [ab, ac, bc]
    }

    /// Vergleicht kanonische Ziegel lexikographisch nach a, dann b und c.
    /// - Parameters:
    ///   - lhs: Linker Ziegel.
    ///   - rhs: Rechter Ziegel.
    /// - Returns: Ob der linke Ziegel in der aufsteigenden Kantenordnung zuerst kommt.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.a, lhs.b, lhs.c) < (rhs.a, rhs.b, rhs.c)
    }

    /// Eine lesbare Darstellung der drei kanonisch sortierten Kanten.
    public var description: String { "Brick(a: \(a), b: \(b), c: \(c))" }

}
