//
//  EulerCore.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//
//  Öffentliche Fassade des Core-Moduls.
//

import Foundation

/// Öffentliche Fassade für Kernfunktionen des Projekts.
///
/// - Hinweis: Die Implementierungsdetails liegen in CoreImpl und sind `internal`.
public enum EulerCore {
    /// Führt einen einfachen Scan über einen A-Bereich aus und liefert gefundene Bricks.
    /// - Parameters:
    ///   - start: Einschließlich Startwert für a.
    ///   - end: Einschließlich Endwert für a.
    /// - Returns: Liste gefundener `Brick`-Werte. (Platzhalter: derzeit leer, bis Brick/Scan implementiert ist.)
    @discardableResult
	public static func runScan(from start: Int, to end: Int) -> [Brick] {
		// Erzeuge zunächst Tripel (Diagnose/Grundlage für spätere Brick-Bildung)
		let triplets = ScanSkeleton.generateTriplets(aStart: start, aEnd: end)
		_ = triplets
		// TODO: Brick-Bildung via Leg-Sharing folgt.
		return []
	}

    /// Prüft, ob zwei Zahlen dieselbe Parität haben (beide gerade oder beide ungerade).
    /// - Parameters:
    ///   - a: Erste Zahl
    ///   - b: Zweite Zahl
    /// - Returns: `true`, wenn gleiche Parität, sonst `false`.
    public static func isSameParity(_ a: Int, _ b: Int) -> Bool {
        (a & 1) == (b & 1)
    }

}

// MARK: - Domain-Erweiterungen

public extension Triplet {
    /// Größter gemeinsamer Teiler aller drei Seiten.
    var scalar: Int { gcd(a, gcd(b, c)) }

    /// True, wenn das Tripel primitiv ist (also gcd == 1).
    var isPrimitive: Bool { scalar == 1 }

    /// Kanonische Ansicht (nur für Anzeige/Vergleich); intern bleibt Reihenfolge frei.
    var normalized: Triplet { self }
}
