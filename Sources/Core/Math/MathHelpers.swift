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
/// - Precondition: Keiner der Werte ist `Int.min`.
@inline(__always)
func gcd(_ x: Int, _ y: Int) -> Int {
    var a = abs(x)
    var b = abs(y)
    while b != 0 { (a, b) = (b, a % b) }
    return a
}

/// Rundet die Quadratwurzel eines 64-Bit-Werts nach unten ab.
/// - Parameter value: Nichtnegativer Radikand.
/// - Returns: Die größte ganze Zahl, deren Quadrat höchstens `value` ist.
func integerSquareRoot(_ value: UInt64) -> UInt64 {
    if value < 2 { return value }
    var root = UInt64(Double(value).squareRoot())
    while root > value / root { root -= 1 }
    while root + 1 <= value / (root + 1) { root += 1 }
    return root
}

/// Prüft, ob ein 64-Bit-Wert ein Quadrat ist.
/// - Parameter value: Nichtnegativer Radikand.
/// - Returns: Die ganzzahlige Wurzel bei einem Quadrat, sonst `nil`.
func perfectSquareRoot(_ value: SquareSum) -> Int? {
    // Für UInt64 liegt die Double-Wurzelschätzung weniger als 0,5 von der
    // ganzzahligen Wurzel eines Quadrats entfernt. Quadrieren prüft exakt.
    let estimate = Double(value).squareRoot()
    // Bis 2^53 ist der Radikand exakt in Double darstellbar.
    // Eine ganzzahlige Wurzel wird dann ohne Rundungsfehler berechnet.
    if value <= 9_007_199_254_740_992 && estimate.rounded(.down) != estimate { return nil }
    let root = UInt64(estimate.rounded())
    let (square, overflow) = root.multipliedReportingOverflow(by: root)
    return !overflow && square == value ? Int(root) : nil
}
