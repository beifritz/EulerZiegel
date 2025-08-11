//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//


import Foundation

//class Triplet : Hashable, CustomStringConvertible {
class Triplet : CustomStringConvertible {
    
    let a, b, c, scalar: GanzZahl
    
    var description: String {
        let result: (a: GanzZahl, b: GanzZahl, c: GanzZahl, s:GanzZahl) = (a, b, c, scalar)
        return "\(result)"
    }
    
    static func == (lhs: Triplet, rhs: Triplet) -> Bool {
        return lhs.a == rhs.a && lhs.b == rhs.b && lhs.c == rhs.c
    }
    
    static func < (lhs: Triplet, rhs: Triplet) -> Bool {
        return lhs.a < rhs.a && lhs.b < rhs.b
    }
    
    convenience init?(_ a: GanzZahl, _ b: GanzZahl) {
        guard let c = (a*a + b*b).sqrt() else {
            return nil
        }
        self.init(a, b, c)
    }
    
    init?(_ num1: GanzZahl, _ num2: GanzZahl, _ num3: GanzZahl) {
        let n = [num1, num2, num3].sorted()
        
        (a, b, c) = (n[0], n[1], n[2])
        scalar = gcd_varadic(a, b, c)
        
        guard isPythagorean else {
            return nil
        }
    }
    
    var isPythagorean: Bool {
        let (aSquared, bSquared, cSquared) = (a * a, b * b, c * c)
        return aSquared + bSquared == cSquared
    }
}
