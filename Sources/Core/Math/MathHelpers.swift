//
//  MathHelpers.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  Math
//

import Foundation

/// Euklidischer Algorithmus für den größten gemeinsamen Teiler.
/// - Parameters:
///   - x: Erster Wert.
///   - y: Zweiter Wert.
/// - Returns: Der nichtnegative größte gemeinsame Teiler beider Werte.
@inline(__always)
func gcd(_ x: Int, _ y: Int) -> Int {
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
func integerSquareRoot(_ value: Int) -> Int {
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
func isSquare(_ x: Int) -> Bool {
    guard x >= 0 else { return false }
    let root = integerSquareRoot(x)
    // Die korrigierte Wurzel garantiert root² ≤ x; die Multiplikation läuft nicht über.
    return root * root == x
}

/// Ganzzahlige Quadratwurzel für 64-Bit-Quadratsummen.
func integerSquareRoot(_ value: UInt64) -> UInt64 {
    if value < 2 { return value }
    var root = UInt64(Double(value).squareRoot())
    while root > value / root { root -= 1 }
    while root + 1 <= value / (root + 1) { root += 1 }
    return root
}

/// Prüft eine Quadratsumme exakt und liefert ihre ganzzahlige Wurzel.
func integralDiagonal(squareSum: SquareSum) -> Int? {
    let root = integerSquareRoot(squareSum)
    return root * root == squareSum ? Int(root) : nil
}

/// Liefert die ganzzahlige Flächendiagonale, sofern sie existiert.
/// - Parameters:
///   - a: Nichtnegative Kante bis zur Suchgrenze.
///   - b: Nichtnegative Kante bis zur Suchgrenze.
/// - Returns: Die ganzzahlige Diagonale oder nil.
func diagonal(_ a: Edge, _ b: Edge) -> Int? {
    precondition(a >= 0 && b >= 0 && a <= EulerCore.maximumEdge && b <= EulerCore.maximumEdge)
    let x = SquareSum(a), y = SquareSum(b)
    return integralDiagonal(squareSum: x * x + y * y)
}

/// Liefert die ganzzahlige Raumdiagonale, sofern sie existiert.
/// - Parameters:
///   - a: Nichtnegative Kante bis zur Suchgrenze.
///   - b: Nichtnegative Kante bis zur Suchgrenze.
///   - c: Nichtnegative Kante bis zur Suchgrenze.
/// - Returns: Die ganzzahlige Diagonale oder nil.
func diagonal(_ a: Edge, _ b: Edge, _ c: Edge) -> Int? {
    precondition([a, b, c].allSatisfy { $0 >= 0 && $0 <= EulerCore.maximumEdge })
    let x = UInt128(a), y = UInt128(b), z = UInt128(c)
    let sum = x * x + y * y + z * z
    if sum == 0 { return 0 }
    var root = UInt128(Double(sum).squareRoot())
    while root > sum / root { root -= 1 }
    while root + 1 <= sum / (root + 1) { root += 1 }
    return root * root == sum ? Int(root) : nil
}

/// Gemeinsamer optionaler Residuenfilter vor der exakten Quadratprüfung.
extension BrickSearchFilters {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Paritätsfilter und zwei ungeraden Kanten.
    func allowsParity(_ a: Edge, _ b: Edge) -> Bool {
		guard contains(.parity) else { return true }
		return a & 1 == 0 || b & 1 == 0
    }

    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Residuenfilter und unmöglichem Rest modulo 16.
    func allowsSquareCandidate(_ value: SquareSum) -> Bool {
        guard contains(.residues) else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}
