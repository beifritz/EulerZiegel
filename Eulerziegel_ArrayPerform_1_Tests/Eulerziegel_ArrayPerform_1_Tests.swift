//
//  Eulerziegel_ArrayPerform_1_Tests.swift
//  Eulerziegel_ArrayPerform_1_Tests
//
//  Created by Fritz Chen on 09.08.25.
//

import Testing


// a: 10_000_000
// min: 12.811
struct Eulerziegel_ArrayPerform_1_Tests {

    let ez = Eulerziegel(a: 10_000_000)
        
    // min: 2.794
    @Test func testCalc() async throws {
        ez.calc()
    }
    
    // min: 4.965
    @Test func testAddScalars() async throws {
        ez.addScalars()
    }

//    // min: 5.108
//    @Test func testSortB() async throws {
//        ez.sortB()
//    }
    
    // min: 4.965
    @Test func testCalcBricks() async throws {
        ez.calcBricks()
    }

}
