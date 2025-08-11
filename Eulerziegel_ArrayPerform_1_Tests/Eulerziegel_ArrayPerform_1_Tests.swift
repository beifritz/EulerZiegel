//
//  Eulerziegel_ArrayPerform_1_Tests.swift
//  Eulerziegel_ArrayPerform_1_Tests
//
//  Created by Fritz Chen on 09.08.25.
//

import Testing


// a: 10_000_000
// min: 12.811

let ez = Eulerziegel(a: 10_000_000)

struct Eulerziegel_ArrayPerform_1_Tests {
    
    // min: 2.794
    @Test func testCalc() throws {
        ez.calc()
   }
    
    // min: 4.965
    @Test func testAddScalars() throws {
        ez.addScalars()
    }

    // min: 4.965
    @Test func testCalcBricks() throws {
        ez.calcBricks()
    }
    
    // min:
    @Test func testPrintEZ() throws {
        print(ez)
    }

}
