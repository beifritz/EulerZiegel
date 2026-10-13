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
	public private(set) var a: Int
	/// Kathete 2 (beliebige Reihenfolge)
	public private(set) var b: Int
	/// Hypotenuse (größte Seite)
	public private(set) var c: Int

	/// Größere der beiden Katheten (berechnet)
	public var high: Int { max(a, b) }
	/// Kleinere der beiden Katheten (berechnet)
	public var low: Int { min(a, b) }

	/// Hotpath-Initialisierung ohne Validierung oder Sortierung.
	/// - Parameters:
	///   - a: Erste Kathete.
	///   - b: Zweite Kathete.
	///   - c: Hypotenuse.
	public init(a: Int, b: Int, c: Int) {
		self.a = a
		self.b = b
		self.c = c
	}

}
