//
//  Eulerziegel.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 14.07.25.
//

import Foundation

typealias GanzZahl = Int
typealias KommaZahl = Double

class Eulerziegel {
    
    private var _bricks: Bricks
    private let _blocks: Blocks
    
    var blocks: [Block] {
        _blocks.notEmptys
    }
    
    var bricks: [Brick] {
        _bricks.get(showScalars: false)
    }
    
    func showCounts() {
        
       // let blks
        
        print()
        print("Bricks:", _bricks.count)
        print("Blocks:", _blocks.count)
        print("Max...:", _blocks.maxValue.frm)
        print("End...:", (0 - 1).frm)
        print()
    }
    
    init(a: GanzZahl) {
        self._blocks = Blocks(a: a)
        self._bricks = Bricks()
    }

    init(m: GanzZahl) {
        self._blocks = Blocks(m: m)
        self._bricks = Bricks()
    }

    func calcBlocks() {
        _blocks.calc()
        _blocks.addScalars()
        _blocks.sort()
    }
    
    func calcBricks() {
        for blk in _blocks.notEmptys {
            let a = blk.a
            for b in blk.bArray {
                for c in _blocks.findc(a, b.b) {
                    _bricks.add(a, b.b, c)
                }
            }
        }
        _bricks.sort()
    }
}
