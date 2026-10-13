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
    /// Erzeugt pythagoräische Tripel für den angegebenen Suchbereich.
    /// - Parameters:
    ///   - start: Einschließlich Startwert für die relevante Kathete.
    ///   - end: Einschließlich Endwert für die relevante Kathete.
    /// - Returns: Generierte pythagoräische Tripel.
    public static func generateTriplets(from start: Int, to end: Int) -> [Triplet] {
        BrickScanner.generateTriplets(aStart: start, aEnd: end)
    }

    /// Führt einen einfachen Scan über einen A-Bereich aus und liefert gefundene Bricks.
    /// - Parameters:
    ///   - start: Einschließlich Startwert für a.
    ///   - end: Einschließlich Endwert für a.
    /// - Returns: Kanonische Euler-Bricks aus drei paarweise pythagoräischen Kanten.
    @discardableResult
		public static func runScan(from start: Int, to end: Int) -> [Brick] {
			BrickScanner.buildBricks(aStart: start, aEnd: end)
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
