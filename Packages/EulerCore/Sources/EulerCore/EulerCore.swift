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
			let bricks = BrickScan.scanA(a, triplets: [])
			if !bricks.isEmpty {
				results += bricks
			}
		}
		return results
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

// MARK: - Hilfsfunktionen (optional öffentlich)
extension EulerCore {
	/// Prüft, ob zwei Zahlen dieselbe Parität haben (beide gerade oder beide ungerade).
	public static func isSameParity(_ a: Int, _ b: Int) -> Bool {
		return (a & 1) == (b & 1)
	}
}
