//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

// PythTriangle

//typealias Blocks = [Block]

import Foundation

struct Blocks: CustomStringConvertible {
    
    private var _data: [Block] = []
    private let _end: (a: GanzZahl, m: GanzZahl)
    private let _maxA: Bool
    
    init(a: GanzZahl) {
        let m = sqrt(Double(a/2)).rounded(.up) + 1
        self._end = (a, m.toInt())
        self._maxA = false
        initData()
    }
    
    init(m: GanzZahl) {
        let n = m - 1
        let a = 2 * m * n
        self._end = (a, m)
        self._maxA = true
        initData()
    }
    
    private mutating func initData() {
        for i in 0...self._end.a {
            _data.append(Block(i, _end.a))
        }
    }
    
    var description: String {
        let a = _data.count - 1
        let b = maxValue
        let (p, s) = countScalars
                
        let txt = "\(type(of: self))(Primitive: %@, Scalare: %@, MaxA: %@, MaxB: %@)"
        let result = String(format: txt, p.frm, s.frm, a.frm, b.frm)
        
        return result
    }
    
    var countScalars: (p: Int, s: Int) {
        let p = _data.map( {$0.countScalarsNO} ).reduce(0, +)
        let s = _data.map( {$0.countScalarsYES} ).reduce(0, +)

        return (p, s)
    }
    
    var noEmptys: [Block] {
        _data.filter(\.noEmpty)
    }
    
    var maxValue: GanzZahl {
        noEmptys.map(\.maxValue).max() ?? 0
    }
    
    private mutating func _add(_ x: GanzZahl, _ z: GanzZahl) {
        
        let (a, b) = x < z ? (x, z) : (z, x)
        
        let endA = _maxA ? a : b
        
        if endA <= _end.a {
            let b = BSide(b: b, s: gcd(a, b))
            _data[a].add(b)
        }
    }
    
    func get(_ a: GanzZahl) -> Block? {
        
        guard _data.indices.contains(a) else {
            return nil
        }
        
        return _data[a]
    }
    
    mutating func addScalars() {
        
        for blk in noEmptys {
            for (a, b) in blk.scalars {
                _add(a, b)
            }
        }
        
    }
    
    mutating func calc() {
        
        for m in 2..._end.m {
            for n in 1..<m {
                
                guard gcd(m, n) == 1 else {
                    continue
                }
                
                let a = m*m - n*n
                let b = 2 * m*n
                
                
                guard gcd(a, b) == 1 else {
                    continue
                }
                
                _add(a, b)
            }
        }
    }
    
    func sort() {
        for var blk in noEmptys {
            blk.sort()
        }
    }
    
    var bricks: [Brick] {
        
        var result:[Brick] = []
        
        for block in noEmptys {
            let a = block.a
            for b in block.sidesB {
                guard let sidesC = get(b)?.findc(block) else {
                    continue
                }
                for c in sidesC {
                    if let brick = Brick(a, b, c) {
                        result.append(brick)
                    }
                }
            }
        }
        return result
    }

    
}

struct BSide: Comparable {
    
    let b, s: GanzZahl

    static func < (lhs: BSide, rhs: BSide) -> Bool {
        return lhs.b < rhs.b
    }
    
    static func == (lhs: BSide, rhs: BSide) -> Bool {
        return lhs.b == rhs.b
    }
    
}

struct Block {
    
    let a: GanzZahl
    let maxScalar: GanzZahl
    private var sides: [BSide] = []
    
    var sidesB: [GanzZahl] {
        sides.map(\.b)
    }
    
    func findc(_ b: Block) -> [GanzZahl] {
        sides.filter({b.sides.contains($0)}).map(\.b)
    }
    
    var noEmpty: Bool {
        !sides.isEmpty
    }
    
    var maxValue: GanzZahl {
        sides.max()?.b ?? 0
    }
    
    var countScalarsNO: Int {
        sides.count(where: {$0.s == 1})
    }
    
    var countScalarsYES: Int {
        sides.count(where: {$0.s >= 2})
    }
    
    init(_ a: GanzZahl, _ end: GanzZahl) {
        self.a = a
        self.maxScalar = a == 0 ? 0 : end / a
    }
    
    mutating func add(_ b: BSide) {
        
        if !sides.contains(b) {
            /*
             guard let b = Triplet(a, b)?.b else {
             return
             }
             */
            //let s = gcd(a, b.b)
            sides.append(b)
        }
    }
    
    mutating func sort() {
        sides.sort(by: <)
    }
    
    var scalars: [(a: GanzZahl, b: GanzZahl)] {
        
        guard maxScalar > 1 else {
            return []
        }
        
        var result: [(GanzZahl, GanzZahl)] = []
        
        for s in 2...maxScalar {
            let sa = s * a
            for side in sides  {
                let n = (sa, s * side.b)
                result.append(n)
            }
        }
        
        return result
    }
}
