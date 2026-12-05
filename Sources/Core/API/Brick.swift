//
//  Brick.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  API
//
//  Wertetyp für Eulersche Backsteine (kanonisch A > B > C, ohne Precondition).
//  Hotpath-Init: branch-optimierte Sortierung ohne Array-Allokation.

import Foundation

/// Ein Euler-Ziegel in kanonischer, absteigender Kantenreihenfolge.
///
/// Die Initialisierung sortiert die Kanten, prüft ihre Flächendiagonalen jedoch nicht.
public struct Brick: Comparable, Hashable, Sendable, CustomStringConvertible {
		/// Die größte Kante.
		public private(set) var a: Edge
		/// Die mittlere Kante.
		public private(set) var b: Edge
		/// Die kleinste Kante.
		public private(set) var c: Edge

	/// Normalisiert die drei Kanten ohne Array-Allokation in absteigende Reihenfolge.
	/// - Parameters:
	///   - a: Erste Kante.
	///   - b: Zweite Kante.
	///   - c: Dritte Kante.
	public init(a: Edge, b: Edge, c: Edge) {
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

    /// Ob positive Kanten keinen gemeinsamen Skalierungsfaktor größer als 1 haben.
    /// Prüft keine Flächendiagonalen; die Initialisierung erlaubt auch Nicht-Ziegel.
    public var isPrimitive: Bool {
        guard c > 0 else { return false }
        return gcd(gcd(a, b), c) == 1
    }

    /// Kantenprodukt; für Suchergebnisse bis `EulerCore.maximumEdge` exakt.
    /// Bei beliebigen durch den Initializer erlaubten Werten kann `Decimal` runden.
    public var volume: Decimal { Decimal(a) * Decimal(b) * Decimal(c) }

    /// Flächentripel der Kanten a und b, sofern gültig.
    public var tripletAB: Triplet? { Triplet(a, b) }
    /// Flächentripel der Kanten a und c, sofern gültig.
    public var tripletAC: Triplet? { Triplet(a, c) }
    /// Flächentripel der Kanten b und c, sofern gültig.
    public var tripletBC: Triplet? { Triplet(b, c) }

    /// Die drei Flächentripel in der Reihenfolge AB, AC, BC; nil bei ungültiger Fläche.
    public var triplets: [Triplet]? {
        guard let ab = tripletAB, let ac = tripletAC, let bc = tripletBC else { return nil }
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
