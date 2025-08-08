//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

//class Brick : CustomDebugStringConvertible, CustomStringConvertible, Hashable, Comparable {
struct Brick : Comparable {

    let a, b, c, scalar: GanzZahl
    
    init?(_ a: GanzZahl, _ b: GanzZahl, _ c: GanzZahl) {
        
        if a < b && b < c {
            self.a = a
            self.b = b
            self.c = c
        } else {
            let s = [a, b, c].sorted(by: <)
            self.a = s[0]
            self.b = s[1]
            self.c = s[2]
        }
        self.scalar = gcd_varadic(a, b, c)

        guard isBrick else {
            return nil
        }
    }
    
//    static func == (lhs: Brick, rhs: Brick) -> Bool {
//        return lhs.a == rhs.a && lhs.b == rhs.b && lhs.c == rhs.c
//    }

    static func < (lhs: Brick, rhs: Brick) -> Bool {
        return lhs.a < rhs.a && lhs.b < rhs.b && lhs.c < rhs.c
    }
    
    private var isBrick: Bool {

        let (aa, bb, cc) = (a * a, b * b, c * c)
        let (ab, ac, bc) = (aa+bb, aa+cc, bb+cc)

        for i in [ab, ac, bc] {
            let s = sqrt(KommaZahl(i))
            guard s.isInt else {
                return false
            }
        }
        
        return true
    }

    
}
