//
//  EulerCore.swift
//  EulerCore
//
//  Einstiegspunkt und öffentliche API-Schnittstelle des Moduls.
//

import Foundation

// MARK: - Öffentliche Schnittstelle
public enum EulerCore {
	
	/// Liefert alle gefundenen Brick-Kombinationen für einen gegebenen Bereich.
	@discardableResult
	public static func runScan(from start: Int, to end: Int) -> [Brick] {
		var results: [Brick] = []
		for a in start...end {
			let bricks: [Brick] = BrickScan.scanA(a, triplets: [])
			if !bricks.isEmpty {
				results.append(contentsOf: bricks)
			}
		}
		return results
	}
	
}

// MARK: - Domain-Eigenschaften für GUI/CLI (ohne Interna zu leaken)
public extension Triplet {
	/// Größter gemeinsamer Teiler aller drei Seiten.
	var scalar: Int {
		gcd(a, gcd(b, c))
	}
	/// True, wenn das Tripel primitiv ist (also gcd == 1).
	var isPrimitive: Bool { scalar == 1 }
	/// Kanonische Ansicht (nur für Anzeige/Vergleich); intern bleibt Reihenfolge frei.
	var normalized: Triplet {

		//		let (x, y) = a <= b ? (a, b) : (b, a)
		//		return Triplet(a: x, b: y, c: c)

		/// schon im init
		return self
	}
}

public extension Brick {
	/// Größter gemeinsamer Teiler über (a,b,c).
	var scalar: Int {
		gcd(a, gcd(b, c))
	}
	/// True, wenn der Brick primitiv ist (gcd == 1).
	var isPrimitive: Bool { scalar == 1 }

	/// Kanonische Ansicht (nur für Anzeige/Vergleich); intern bleibt Reihenfolge frei.
	var normalized: Brick {
		/// schon im init
		return self
	}
}

// MARK: - Hilfsfunktionen (optional öffentlich)
extension EulerCore {
	
	/// Prüft, ob zwei Zahlen dieselbe Parität haben (beide gerade oder beide ungerade).
	public static func isSameParity(_ a: Int, _ b: Int) -> Bool {
		return (a & 1) == (b & 1)
	}
	
	/// Führt einen Testlauf mit Logging durch – nur zum Debuggen.
	public static func demo() {
		print("EulerCore Demo: Start")
		let demoBricks = runScan(from: 10, to: 50)
		print("Gefundene Bricks: \(demoBricks.count)")
		for brick in demoBricks.prefix(5) {
			print("→", brick)
		}
		print("EulerCore Demo: Ende")
	}
	
}
