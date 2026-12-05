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

		/// Das Produkt der drei Kanten.
		///
		/// Bei einem Überlauf von `Int` bricht die Berechnung im geprüften Build ab.
		public var volume: Int { a * b * c }
}
