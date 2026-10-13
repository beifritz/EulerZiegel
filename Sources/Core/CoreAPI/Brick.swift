//
//  Brick.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//
//  Wertetyp für Eulersche Backsteine (kanonisch A > B > C, ohne Precondition).
//  Hotpath-Init: branch-optimierte Sortierung ohne Array-Allokation.

public struct Brick: Hashable, Sendable, CustomStringConvertible {
	public private(set) var a: Int
	public private(set) var b: Int
	public private(set) var c: Int

	/// Normalisiert die drei Kanten ohne Array-Allokation in absteigende Reihenfolge.
	/// - Parameters:
	///   - a: Erste Kante.
	///   - b: Zweite Kante.
	///   - c: Dritte Kante.
	public init(a: Int, b: Int, c: Int) {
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

	public var description: String { "Brick(a: \(a), b: \(b), c: \(c))" }

		public var volume: Int { a * b * c }
}
