//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

// PythTriangle

//typealias Blocks = [Block]

import Foundation

class Blocks {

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
        let n = m - 0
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
    
    var count: (Int, Int) {
        let a = _data.count
        let b = _data.map( {$0.bArray.count} ).reduce(0, +)
        return (a, b)
    }

    var notEmptys: [Block] {
        _data.filter { $0.bArray.isEmpty == false }
    }
    
    var maxValue: GanzZahl {
        _data.map({$0.maxValue}).max() ?? 0
    }
    
    private func add(_ a: GanzZahl, _ b: GanzZahl) {
        
        let (x, y) = a < b ? (a, b) : (b, a)
        
        let endA = _maxA ? x : y
        
        if endA <= _end.a {
            _data[x].add(y)
        }
    }
    
    private func get(_ a: GanzZahl) -> Block? {
        guard a <= _end.a else {
            return nil
        }

        return _data[a]
    }
    
    func findc(_ a: GanzZahl, _ b: GanzZahl) -> [GanzZahl] {
        
        guard let aBlock = get(a)?.bArray.map({$0.b}) else {
            return []
        }
        
        guard let bBlock = get(b)?.bArray.map({$0.b}) else {
            return []
        }

        let cBlock = aBlock.filter { bBlock.contains($0) }
        
        return cBlock
    }
    
    func addScalars() {
        
        for blk in notEmptys {
            for (a, b) in blk.scalars {
                add(a, b)
            }
        }
    }
    
    func calc() {
        
        for m in 2..._end.m {
            for n in 1..<m {
                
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
                
                add(a, b)
            }
        }
    }

    func sort() {
        notEmptys.forEach({ $0.sort() })
    }
}

class Block: CustomStringConvertible {
    
    var description: String {
        "(\(a), \(_bArray))"
    }
    
    let a: GanzZahl
    private let _maxScalar: GanzZahl
    private var _bArray: [(b: GanzZahl, s: GanzZahl)] = []

    var bArray: [(b: GanzZahl, s: GanzZahl)] {
        _bArray
    }

    var maxValue: GanzZahl {
        let m = _bArray.map {$0.b}.max() ?? 0
        return max(a,m)
    }

    init(_ a: GanzZahl, _ end: GanzZahl) {
        self.a = a
        self._maxScalar = a == 0 ? 0 : end / a
    }

    func add(_ b: GanzZahl) {
        
        if !_bArray.contains(where: {$0.b == b}) {
            /*
            guard let b = Triplet(a, b)?.b else {
                return
            }
             */
            let s = gcd(a, b)
            _bArray.append((b, s))
        }
    }

    func sort() {
        _bArray.sort(by: <)
    }
    
    var scalars: [(a: GanzZahl, b: GanzZahl)] {
        
        guard _maxScalar > 1 else {
            return []
        }
        
        var result: [(GanzZahl, GanzZahl)] = []

        for s in 2..._maxScalar {
            for (b, _) in _bArray {
                let n = (a*s, b*s)
                result.append(n)
            }
        }
        
        return result
    }
}
