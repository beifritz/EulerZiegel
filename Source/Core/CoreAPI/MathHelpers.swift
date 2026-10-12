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

/// Variadische gcd-Hilfsfunktion.
@inlinable
public func gcd_variadic(_ values: Int...) -> Int {
    guard var g = values.first else { return 0 }
    for v in values.dropFirst() { g = gcd(g, v) }
    return g
}

/// Fallback-Definition eines ±-Operators als Funktion, falls im Code verwendet.
/// Gibt (a+b, a-b) zurück.
@inlinable
public func plusMinus(_ a: Int, _ b: Int) -> (Int, Int) { (a + b, a - b) }

/// Euklidischer Algorithmus für den größten gemeinsamen Teiler.
/// - Parameters:
///   - x: Erster Wert
///   - y: Zweiter Wert
/// - Returns: gcd(x,y)
@inline(__always)
public func gcd(_ x: Int, _ y: Int) -> Int {
	var a = abs(x), b = abs(y)
	while b != 0 { (a, b) = (b, a % b) }
	return a
}

/// Prüft, ob ein `Int` ein perfektes Quadrat ist.
///
/// Pipeline: Residuen‑Gate → Double.sqrt → Off‑by‑one Korrektur.
/// - Parameter x: Zu prüfender (nichtnegativer) Integer.
/// - Returns: `true` wenn Quadrat, sonst `false`.
@inlinable
public func isSquare(_ x: Int) -> Bool {
	if x < 0 { return false }
	if x < 2 { return true }
	guard residueGate(x) else { return false }

	let r = Int(Double(x).squareRoot())
	// Off-by-one Korrektur, falls Double.sqrt abrundet
	let r2 = r * r
	if r2 == x { return true }
	let rp1 = r + 1
	return rp1 > 0 && rp1 * rp1 == x
}

/// Schneller Residuen-Vorfilter für Quadratzahlenprüfungen.
/// Nutzt typische Ausschlussmuster (mod 4/8/3/5/7), um offensichtliche Nicht‑Quadrate früh zu verwerfen.
/// - Parameter x: Zu prüfender nichtnegativer Integer.
/// - Returns: `true`, wenn der Wert die Residuen-Checks besteht (kann Quadrat sein), sonst `false`.
@inlinable
public func residueGate(_ x: Int) -> Bool {
	if x < 0 { return false }
	if x < 2 { return true } // 0,1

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
