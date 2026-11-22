//
//  Triplet.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  CoreImpl
//
//  Wertetyp für pythagoräische Tripel.
//  Semantik: a,b = Katheten (Reihenfolge beliebig), c = Hypotenuse (größte Seite).

/// Ein pythagoräisches Tripel mit zwei Katheten und einer Hypotenuse.
///
/// Der Typ speichert die Katheten in der übergebenen Reihenfolge und validiert
/// die pythagoräische Gleichung nicht.
struct Triplet: Hashable, Sendable {
	/// Die erste Kathete.
	private(set) var a: Int
	/// Die zweite Kathete.
	private(set) var b: Int
	/// Die Hypotenuse.
	private(set) var c: Int

	/// Die größere der beiden Katheten.
	var high: Int { max(a, b) }
	/// Die kleinere der beiden Katheten.
	var low: Int { min(a, b) }

	/// Hotpath-Initialisierung ohne Validierung oder Sortierung.
	/// - Parameters:
	///   - a: Erste Kathete.
	///   - b: Zweite Kathete.
	///   - c: Hypotenuse.
	///
	/// Die Werte werden nicht auf Positivität oder die pythagoräische Gleichung geprüft.
	init(a: Int, b: Int, c: Int) {
		self.a = a
		self.b = b
		self.c = c
	}

}

extension Triplet {
	/// Der größte gemeinsame Teiler aller drei Seiten.
	var scalar: Int { gcd(a, gcd(b, c)) }

	/// Gibt an, ob das Tripel primitiv ist.
	var isPrimitive: Bool { scalar == 1 }

}
