//
//  MathHelpers.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  CoreAPI
//

import Foundation

/// Euklidischer Algorithmus für den größten gemeinsamen Teiler.
/// - Parameters:
///   - x: Erster Wert.
///   - y: Zweiter Wert.
/// - Returns: Der nichtnegative größte gemeinsame Teiler beider Werte.
@inline(__always)
public func gcd(_ x: Int, _ y: Int) -> Int {
	var a = abs(x)
	var b = abs(y)
	while b != 0 { (a, b) = (b, a % b) }
	return a
}

/// Berechnet die abgerundete Quadratwurzel exakt im Integer-Zahlenbereich.
/// Die Gleitkommaschätzung wird durch Divisionen in beide Richtungen korrigiert.
/// - Parameter value: Nichtnegative ganze Zahl.
/// - Returns: Größtes r mit r² ≤ value.
/// - Precondition: value ist nicht negativ.
@inlinable
public func integerSquareRoot(_ value: Int) -> Int {
    precondition(value >= 0)
    if value < 2 { return value }
    var root = Int(Double(value).squareRoot())
    while root > value / root { root -= 1 }
    while root + 1 <= value / (root + 1) { root += 1 }
    return root
}

/// Prüft exakt, ob ein Int ein Quadrat ist; ohne implizite Vorfilter.
/// - Parameter x: Zu prüfender Wert, einschließlich negativer Zahlen.
/// - Returns: true für nichtnegative Quadratzahlen, sonst false.
@inlinable
public func isSquare(_ x: Int) -> Bool {
    guard x >= 0 else { return false }
    let root = integerSquareRoot(x)
    // Die korrigierte Wurzel garantiert root² ≤ x; die Multiplikation läuft nicht über.
    return root * root == x
}

/// Schneller Residuen-Vorfilter für Quadratzahlenprüfungen.
/// Nutzt Ausschlussmuster modulo 4, 8, 3, 5 und 7. Ein positives Ergebnis
/// beweist nicht, dass der Wert ein Quadrat ist.
/// - Parameter x: Der zu prüfende Wert.
/// - Returns: `true`, wenn `x` alle Residuenprüfungen besteht.
@inlinable
public func residueGate(_ x: Int) -> Bool {
	if x < 0 { return false }
	if x < 2 { return true }  // 0,1

	// mod 4: Quadrate sind 0 oder 1
	let m4 = x & 3
	if m4 == 2 || m4 == 3 { return false }

	// mod 8: Quadrate sind 0,1,4
	let m8 = x & 7
	if !(m8 == 0 || m8 == 1 || m8 == 4) { return false }

	// mod 3: Quadrate sind 0,1
	let m3 = x % 3
	if m3 == 2 { return false }

	// mod 5: Quadrate sind 0,1,4
	let m5 = x % 5
	if !(m5 == 0 || m5 == 1 || m5 == 4) { return false }

	// mod 7: Quadrate sind 0,1,2,4
	let m7 = x % 7
	if !(m7 == 0 || m7 == 1 || m7 == 2 || m7 == 4) { return false }

	return true
}

/// Gemeinsamer optionaler Residuenfilter vor der exakten Quadratprüfung.
extension BrickSearchFilters {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Paritätsfilter und zwei ungeraden Kanten.
    func allowsParity(_ a: Int, _ b: Int) -> Bool {
        !contains(.parity) || a & 1 == 0 || b & 1 == 0
    }

    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Residuenfilter und unmöglichem Rest modulo 16.
    func allowsSquareCandidate(_ value: Int) -> Bool {
        guard contains(.residues) else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}
