//
//  Eulerziegel.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 14.07.25.
//

import Foundation

typealias GanzZahl = Block.GanzZahl
typealias KommaZahl = Double

class Eulerziegel : CustomStringConvertible {
    
    var description: String {
        "\(_blocks)\n\(_bricks)"
    }
    
    private var _bricks = Bricks()
    private var _blocks: Blocks
    
    var blocks: [Block] {
        _blocks.noEmptys
    }
    
    var bricks: [Brick] {
        _bricks.get(showScalars: false)
    }
    
    init(a: GanzZahl) {
        self._blocks = Blocks(a: a)
    }

    init(m: GanzZahl) {
        self._blocks = Blocks(m: m)
   }

    func calcBlocks() {
        calc()
        addScalars()
    }
    
    func calc() {
        _blocks.calc()
    }
    func addScalars() {
        _blocks.addScalars()
    }
 
    func calcBricks() {
        for brick in _blocks.bricks {
            _bricks.add(brick)
        }
    }
}
