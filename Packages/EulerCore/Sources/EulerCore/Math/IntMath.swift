 
import Foundation

/// Sammlung von integer-basierten Math-Funktionen, inkl. Varianten auf "Ersatzbank" für Benchmarks & Vergleich.
public enum IntMath {

	/// Schneller Ausschluss via Quadratrückständen mod 16.
	/// Quadrate mod 16 sind nur {0,1,4,9}.
	@inlinable @inline(__always)
	public static func canBePerfectSquareFast(_ n: Int) -> Bool {
		if n < 0 { return false }
		let r = n & 15              // n mod 16
									// Bits 0,1,4,9 gesetzt:
		let mask: Int = 0b10_0001_0011  // 0x213, dez 531
		return ((mask >> r) & 1) == 1
	}

	/// Exakte Quadratsprüfung: schneller Filter, dann sqrt-Check.
	@inlinable @inline(__always)
	public static func isPerfectSquare(_ n: Int) -> Bool {
		if n < 0 { return false }
		if !canBePerfectSquareFast(n) { return false }
		let r = Int(Double(n).squareRoot())
		return r &* r == n || (r &+ 1) &* (r &+ 1) == n
	}

    // MARK: - 0) Wann welche nehmen?
    ///    •    clean: wenn Lesbarkeit & Korrektheit Priorität haben (meist völlig ausreichend).
    ///    •    fast: für Hotpaths mit sehr vielen Nicht-Quadraten; die Filter sparen spürbar Divisionen/Iterationen.
    
    // MARK: - 1) Lesbare, robuste Variante (Integer-Newton)
	@inlinable @inline(__always)
	public static func isPerfectSquare_clean(_ n: UInt64) -> Bool {
        // Triviales
        if n < 2 { return true }
        // Grobe Untergrenze für Startwert (höchstes Bit ~ 2^k → sqrt ~ 2^(k/2))
        let bits = 64 &- n.leadingZeroBitCount   // effektive Bitlänge
        var x = UInt64(1) << UInt64((bits + 1) >> 1)  // Start ~ 2^ceil(k/2)
        
        // Integer-Newton: x_{k+1} = (x + n/x) / 2
        // Konvergiert sehr schnell (ca. 5–7 Iterationen für 64-bit)
        while true {
            let nx = (x + n / x) >> 1
            if nx >= x { break }
            x = nx
        }
        
        // x ist floor(sqrt(n)) oder knapp darüber → exakt testen
        return x &* x == n
    }
    
    // MARK: - 2) Fast-Variante mit leichten Filtern + Newton
	@inlinable @inline(__always)
	public static func isPerfectSquare_fast(_ n: UInt64) -> Bool {
        if n < 2 { return true }
        
        // Schnelle Ausschlüsse über Restklassen:
        //  - Quadrate mod 16 sind nur 0,1,4,9 → alles andere raus
        //  - Optional: mod 3 & mod 5 sparen oft zusätzlich Arbeit
        let m16 = n & 0xF
        if m16 != 0 && m16 != 1 && m16 != 4 && m16 != 9 { return false }
        let m3  = n % 3
        if m3 == 2 { return false }
        let m5  = n % 5
        if !(m5 == 0 || m5 == 1 || m5 == 4) { return false }
        
        // Startwert wie oben
        let bits = 64 &- n.leadingZeroBitCount
        var x = UInt64(1) << UInt64((bits + 1) >> 1)
        
        // 5 Newton-Schritte reichen für 64-bit typischerweise
        // (Fixe Schrittzahl vermeidet Branching; kannst du auch als while wie oben schreiben.)
        x = (x + n / x) >> 1
        x = (x + n / x) >> 1
        x = (x + n / x) >> 1
        x = (x + n / x) >> 1
        x = (x + n / x) >> 1
        
        // Eine letzte Korrektur falls wir 1 über dem Fixpunkt sind
        while x &* x > n { x &-= 1 }
        
        return x &* x == n
    }
    
    // MARK: - 3) Und zum Gegencheck eine “naive” Referenz über sqrt(Double) (nur für Tests/Vergleiche)
	@inlinable @inline(__always)
	public static func isPerfectSquare_doubleRef(_ n: UInt64) -> Bool {
        let r = UInt64(Double(n).squareRoot())
        return r &* r == n || (r &+ 1) &* (r &+ 1) == n  // wegen Double-Rundung
    }
}
