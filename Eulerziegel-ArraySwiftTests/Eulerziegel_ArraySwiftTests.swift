//
//  Eulerziegel_ArraySwiftTests.swift
//  Eulerziegel-ArraySwiftTests
//
//  Created by Fritz Chen on 15.07.25.
//

import Testing
import Foundation

let e = 1_000_000
let end: GanzZahl = (e / 2).sqrt()

typealias ARGS = (end: GanzZahl, cnt: GanzZahl)

let argsA: [ARGS] = [
    (     1_000,     5),
    (    10_000,    19),
    (    50_000,    44),
    ( 1_000_000,   226),
]

let argsM: [ARGS] = [
    (        23,     6),
    (        71,    24),
    (       224,    88),
    (       500,   225),
]

let argsBlocks: [ARGS] = [
    (       100,    10),
    (       500,    10),
    (     1_000,     5),
]

struct Eulerziegel_ArraySwiftTests {
    
    private func calc(_ ez: Eulerziegel, cnt: GanzZahl) {
        ez.calcBlocks()
        ez.calcBricks()
        
        /*
         print()
         print("*** showCounts ***")
         ez.showCounts()
         */
        
        #expect(ez.bricks.count == cnt)
    }
    
    // min: 1.471
    @Test("Calc A", arguments: argsA )
    func testCalcA(_ i: ARGS) async throws {
        
        let ez: Eulerziegel
        ez = Eulerziegel(a: i.end)
        calc(ez, cnt: i.cnt)
//        for i in ez.bricks.sorted() {
//            print(i)
//        }
        print(ez)
    }
    
    // min: 2.258 / 2.559
    @Test("Calc M", arguments: argsM )
    func testCalcM(_ i: ARGS) async throws {
        
        let ez: Eulerziegel
        ez = Eulerziegel(m: i.end)
        calc(ez, cnt: i.cnt)
        
//        for i in ez.bricks.sorted() {
//            print(i)
//        }
        print(ez)
    }
    
    // min: 5.440 seconds
    @Test("Class Blocks No Scalars", arguments: argsBlocks )
    func testClassBlocksNoScalars(_ i: ARGS) async throws {
        let blocks = Blocks(m: i.end * i.cnt)
        
        blocks.calc()
        print("+ Info m: \(i.end), \(blocks)")

    }

    // min: 4.656
    @Test("Class Blocks With Scalars", .timeLimit(.minutes(1)) ,arguments: argsBlocks )
    func testClassBlocksWithScalars(_ i: ARGS) async throws {
        let blocks = Blocks(m: i.end)
        
        blocks.calc()
        blocks.addScalars()

        print("+ Info m: \(i.end), \(blocks)")
        
    }

}
