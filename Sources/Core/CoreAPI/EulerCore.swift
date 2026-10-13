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

/// Steuert, ob die Brute-Force-Suche unmögliche Paritätskombinationen überspringt.
public enum BruteForceParityStrategy: Sendable {
    /// Prüft jede kanonische Kombination mit Schrittweite 1.
    case none

    /// Erzeugt nur Kombinationen mit höchstens einer ungeraden Kante.
    ///
    /// Zwei ungerade Kanten können keine ganzzahlige Flächendiagonale besitzen,
    /// weil die Summe ihrer Quadrate kongruent zu 2 modulo 4 ist.
    case oddStride
}

/// Die öffentliche Fassade für Tripel-Erzeugung und Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `CoreImpl` verborgen.
public enum EulerCore {
    /// Erzeugt pythagoräische Tripel für den angegebenen Suchbereich.
    /// - Parameters:
    ///   - start: Einschließlich Startwert für die relevante Kathete.
    ///   - end: Einschließlich Endwert für die relevante Kathete.
    /// - Returns: Generierte pythagoräische Tripel.
    public static func generateTriplets(from start: Int, to end: Int) -> [Triplet] {
        EuclidBrickScanner.generateTriplets(aStart: start, aEnd: end)
    }

    /// Sucht Euler-Ziegel über einen Bereich möglicher gemeinsamer Katheten.
    /// - Parameters:
    ///   - start: Kleinste eingeschlossene Kathete.
    ///   - end: Größte eingeschlossene Kathete.
    /// - Returns: Kanonische Euler-Bricks aus drei paarweise pythagoräischen Kanten.
    @discardableResult
    public static func runScan(from start: Int, to end: Int) -> [Brick] {
        EuclidBrickScanner.buildBricks(aStart: start, aEnd: end)
    }

    /// Sucht Euler-Ziegel durch direktes Durchlaufen aller Kantenkombinationen.
    ///
    /// Anders als ``runScan(from:to:)`` erzeugt diese Referenzimplementierung
    /// keine pythagoräischen Tripel vorab. Der Bereich gilt für jede der drei
    /// Kanten und das Ergebnis ist bereits kanonisch sortiert.
    /// - Parameters:
    ///   - start: Kleinster eingeschlossener Kantenwert; muss positiv sein.
    ///   - end: Größter eingeschlossener Kantenwert.
    ///   - parityStrategy: Optionale Schleifenverkürzung über Paritätsregeln.
    /// - Returns: Euler-Ziegel ohne Duplikate.
    public static func runBruteForceScan(
        from start: Int,
        to end: Int,
        parityStrategy: BruteForceParityStrategy = .oddStride
    ) -> [Brick] {
        BruteForceBrickScanner.scan(
            from: start,
            to: end,
            parityStrategy: parityStrategy
        )
    }

    /// Prüft, ob zwei Zahlen dieselbe Parität haben (beide gerade oder beide ungerade).
    /// - Parameters:
    ///   - a: Erste Zahl.
    ///   - b: Zweite Zahl.
    /// - Returns: `true`, wenn gleiche Parität, sonst `false`.
    public static func isSameParity(_ a: Int, _ b: Int) -> Bool {
        (a & 1) == (b & 1)
    }

}

// MARK: - Domain-Erweiterungen

public extension Triplet {
    /// Der größte gemeinsame Teiler aller drei Seiten.
    var scalar: Int { gcd(a, gcd(b, c)) }

    /// Gibt an, ob das Tripel primitiv ist.
    var isPrimitive: Bool { scalar == 1 }

    /// Eine Ansicht des Tripels in seiner gespeicherten Reihenfolge.
    var normalized: Triplet { self }
}
