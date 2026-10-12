//
//  Triplet.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//
//  Wertetyp für pythagoräische Tripel.
//  Semantik: a,b = Katheten (Reihenfolge beliebig), c = Hypotenuse (größte Seite).

public struct Triplet: Hashable, Sendable {
	/// Kathete 1 (beliebige Reihenfolge)
	public let a: Int
	/// Kathete 2 (beliebige Reihenfolge)
	public let b: Int
	/// Hypotenuse (größte Seite)
	public let c: Int

	/// Größere der beiden Katheten (berechnet)
	public var high: Int { max(a, b) }
	/// Kleinere der beiden Katheten (berechnet)
	public var low: Int { min(a, b) }

//	/// Hotpath-Init: keine Sortierung/Checks, c ist Hypotenuse per Konvention.
//	/// - Parameters:
//	///   - a: Kathete 1
//	///   - b: Kathete 2
//	///   - c: Hypotenuse
//	@inlinable
//	public init(a: Int, b: Int, c: Int) {
//		self.a = a
//		self.b = b
//		self.c = c
//	}

}


