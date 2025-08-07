//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

// PythTriangle

//typealias Blocks = [Block]

import Foundation

typealias Point2D = (a: GanzZahl, b: GanzZahl)

class Blocks: CustomStringConvertible {
    
    private var _data: [Block] = []
    
    /// ends from array and calc
    /// - Parameter a: is the end of array
    /// - Parameter m: is the end of euklit cals
    private let _end: (a: GanzZahl, m: GanzZahl)
    
    /// if true then a side else b side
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
    
    private func initData() {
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
    
    var all: [Block] {
        _data
    }
    
    var maxValue: GanzZahl {
        noEmptys.map(\.maxValue).max() ?? 0
    }
    
    private func _add(_ x: GanzZahl, _ y: GanzZahl) {
        
        let (a, b) = x < y ? (x, y) : (y, x)
        
        let endA = _maxA ? a : b
        
        if endA <= _end.a {
            let b = Side(side: b, scalar: gcd(a, b))
            _data[a].add(b)
        }
    }
    
    func get(_ a: GanzZahl) -> Block? {
        
        guard _data.indices.contains(a) else {
            return nil
        }
        
        return _data[a]
    }
    
    func addScalars() {
        
        for blk in noEmptys {
            for (a, b) in blk.scalars {
                _add(a, b)
            }
        }
        
    }
    
    func calc() {
        
        for m in 2..._end.m {
            let von = (m & 1) + 1
            for n in stride(from: von, through: m, by: 2) {
                
                guard gcd(m, n) == 1 else {
                    continue
                }
                
                let a = m*m - n*n
                let b = 2 * m*n
                
                /*
                guard gcd(a, b) == 1 else {
                    continue
                }
                */
                
                _add(a, b)
            }
        }
    }
    
    func sortB() {
        for a in noEmptys.map(\.a.side) {
            //let re = _data[blk.a.side].bSides.sorted(by: {$0 < $1})
            _data[a].sortBSides()
            //print("++++++++", re)
            //a.sortBSides()
        }
    }
    
    var bricks: [Brick] {
        
        var result: [Brick] = []
        
        for block in noEmptys {
            let a = block.a.side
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

struct Side: Comparable, CustomStringConvertible {
    
    var description: String {
        "(side: \(side), scalar: \(scalar))"
    }
    
    let side, scalar: GanzZahl

    static func < (lhs: Side, rhs: Side) -> Bool {
        lhs.side < rhs.side // && lhs.scalar < rhs.scalar
    }
    
    static func == (lhs: Side, rhs: Side) -> Bool {
        lhs.side == rhs.side //&& lhs.scalar == rhs.scalar
    }
}

struct Block {
    
    let a: Side
    var bSides: [Side] = []
    
    var maxScalar: GanzZahl {
        a.scalar
    }

    var sidesB: [GanzZahl] {
        bSides.map(\.side)
    }
    
    func findc(_ b: Block) -> [GanzZahl] {
        bSides.filter({bb in b.bSides.contains(where: {$0 == bb} )}).map(\.side)
    }
    
    var noEmpty: Bool {
        !bSides.isEmpty
    }
    
    var maxValue: GanzZahl {
        bSides.max()?.side ?? 0
    }
    
    var countScalarsNO: Int {
        bSides.count(where: {$0.scalar == 1})
    }
    
    var countScalarsYES: Int {
        bSides.count(where: {$0.scalar >= 2})
    }
    
    init(_ a: GanzZahl, _ end: GanzZahl) {
        let scalar = a == 0 ? 0 : end / a
        self.a = Side(side: a, scalar: scalar)
    }
    
    mutating func add(_ b: Side) {
        
        if !bSides.contains(b) {
            /*
             guard let b = Triplet(a, b)?.b else {
             return
             }
             */
            //let s = gcd(a, b.b)
            bSides.append(b)
            //bSides += [b]
        }
    }
    
    mutating func sortBSides() {
        bSides.sort(by: <)
    }
    
    var scalars: [Point2D] {
        
        guard maxScalar > 1 else {
            return []
        }
        
        var result: [Point2D] = []
        
        for s in 2...maxScalar {
            let sa = s * a.side
            for b in bSides  {
                let n = (sa, s * b.side)
                result.append(n)
            }
        }
        
        return result
    }
}
