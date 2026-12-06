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

/// Ganzzahlige Quadratwurzel für 64-Bit-Quadratsummen.
func integerSquareRoot(_ value: UInt64) -> UInt64 {
    if value < 2 { return value }
    var root = UInt64(Double(value).squareRoot())
    while root > value / root { root -= 1 }
    while root + 1 <= value / (root + 1) { root += 1 }
    return root
}

/// Liefert die ganzzahlige Wurzel eines Quadrats, sonst nil.
func perfectSquareRoot(_ value: SquareSum) -> Int? {
    // Für UInt64 liegt die Double-Wurzelschätzung weniger als 0,5 von der
    // ganzzahligen Wurzel eines Quadrats entfernt. Quadrieren prüft exakt.
    let root = UInt64(Double(value).squareRoot().rounded())
    let (square, overflow) = root.multipliedReportingOverflow(by: root)
    return !overflow && square == value ? Int(root) : nil
}
