
import Foundation

/// Prüft für fixiertes a, ob es b,c (< a) gibt so dass
/// a^2 + b^2, a^2 + c^2 und b^2 + c^2 Quadrate sind.
/// Wir benutzen vorberechnete Tripel: wenn (a,b) ein Tripel-Hypotenusenpaar ist,
/// dann ist a^2 + b^2 ein Quadrat. Dasselbe für (a,c) und (b,c).
public enum BrickScan {

    /// Liefert gefundene Bricks für ein festes a.
    public static func scanA(_ a: Int, triplets: [Triplet] = []) -> [Brick] {
        if a <= 2 { return [] }
        let aa = a*a
        // Kante: alle b,c < a
        // Wir nutzen schnelle isPerfectSquare-Checks als Vorsortierung/Fallback.
        // Zusätzlich: Parität-Hinweis – wenn (a,b) als Tripel vorkommt, sind Paritäten bereits „günstig“.

        // Index triplets by leg value -> Menge passender Partner
        var partners: [Int: Set<Int>] = [:]
        partners.reserveCapacity(256)
        for t in triplets {
            let x = t.x, y = t.y
            if x == a { partners[y, default: []].insert(x) }  // symmetrisch behandeln
            if y == a { partners[x, default: []].insert(y) }
        }

        var bricks: [Brick] = []
        // naive Doppelschleife für b,c
        var b = a - 1
        while b >= 1 {
            let bb = b*b
            // schneller Filter: a^2 + b^2 muss Quadrat sein
            if !isPerfectSquare(aa &+ bb) {
                b &-= 1; continue
            }
            var c = b - 1
            while c >= 1 {
                let cc = c*c
                // 1) schneller Residuen-Filter
				let ok1 = IntMath.canBePerfectSquareFast(aa &+ cc)
				let ok2 = IntMath.canBePerfectSquareFast(bb &+ cc)
                if !ok1 || !ok2 { c &-= 1; continue }

                if isPerfectSquare(aa &+ cc) && isPerfectSquare(bb &+ cc) {
                    bricks.append(Brick(a: a, b: b, c: c))
                }
                c &-= 1
            }
            b &-= 1
        }
        return bricks
    }
}
