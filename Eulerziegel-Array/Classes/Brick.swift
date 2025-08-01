//
//  Brick.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

class Bricks {
    private var _data: [Brick] = []
    
    var count: (p: Int, s: Int) {
        let a = _data.count(where: {$0.scalar == 1})
        let b = _data.count(where: {$0.scalar >= 2})
        return (a, b)
    }
    
    func get(showScalars: Bool) -> [Brick] {
        guard showScalars else {
            return _data.filter({$0.scalar == 1})
        }
        return _data
    }
    
    func sort() {
        _data.sort(by: <)
    }
    
    func add(_ a: GanzZahl, _ b: GanzZahl, _ c: GanzZahl) {
        
        guard let brick = Brick(a, b, c) else {
            return
        }
        
        if !_data.contains(brick) {
            _data.append(brick)
        }
    }
}

class Brick : CustomDebugStringConvertible, CustomStringConvertible, Hashable, Comparable {
    
    var debugDescription: String {
        "{(\(a.frm), \(b.frm), \(c.frm)), \(scalar.frm)}"
    }
    
    var description: String {
        "\(type(of: self))(a: \(a.frm), b: \(b.frm), c: \(c.frm), scalar: \(scalar.frm))"
    }
    
    let a, b, c, scalar: GanzZahl
    
    init?(_ a: GanzZahl, _ b: GanzZahl, _ c: GanzZahl) {

        let s = [a, b, c].sorted(by: <)
        
        self.a = s[0]
        self.b = s[1]
        self.c = s[2]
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
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(a)
        hasher.combine(b)
        hasher.combine(c)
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
