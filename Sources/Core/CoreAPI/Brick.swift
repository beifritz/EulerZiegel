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
	public let a: Int
	public let b: Int
	public let c: Int

//	/// Kanonischer Init: normalisiert auf A > B > C (keine Precondition, kein Array).
//	/// - Parameters:
//	///   - a: Seite 1
//	///   - b: Seite 2
//	///   - c: Seite 3
//	@inlinable
//	public init(a: Int, b: Int, c: Int) {
//		var x = a, y = b, z = c
//		if y > x { swap(&x, &y) }
//		if z > x { swap(&x, &z) }
//		if z > y { swap(&y, &z) }
//		self.a = x; self.b = y; self.c = z
//	}

	public var description: String { "Brick(a: \(a), b: \(b), c: \(c))" }

	// Legacy/Convenience
	public var edge: (Edge, Edge, Edge) { (Edge(a), Edge(b), Edge(c)) }
	public var volume: Int { a * b * c }
}
