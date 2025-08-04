//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

struct Bricks: CustomStringConvertible {
    
    private var _data: [Brick] = []
    
    var description: String {
        let (p ,s) = (
            _data.count(where: {$0.scalar == 1}),
            _data.count(where: {$0.scalar >= 2})
        )
        
        let txt = "\(type(of: self))(Primitive: %@, Scalare: %@)"
        let result = String(format: txt, p.frm, s.frm)
        
        return result
    }
    
    func get(showScalars: Bool) -> [Brick] {
        if showScalars {
            return _data.filter({$0.scalar >= 2})
        } else {
            return _data.filter({$0.scalar == 1})
        }
    }
    
    mutating func sort() {
        _data.sort(by: <)
    }
    
    mutating func add(_ brick: Brick) {
        if !_data.contains(brick) {
            _data.append(brick)
        }
    }
    
    mutating func calc(_ bricks: [Brick]) {
        for brick in bricks {
            self.add(brick)
        }
    }
    
}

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
    
    static func == (lhs: Brick, rhs: Brick) -> Bool {
        return lhs.a == rhs.a && lhs.b == rhs.b && lhs.c == rhs.c
    }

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
