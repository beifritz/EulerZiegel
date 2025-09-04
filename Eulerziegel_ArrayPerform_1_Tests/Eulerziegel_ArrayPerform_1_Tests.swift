//
//  Eulerziegel_ArrayPerform_1_Tests.swift
//  Eulerziegel_ArrayPerform_1_Tests
//
//  Created by Fritz Chen on 09.08.25.
//

import Testing

// a: 10_000_000
// min: 12.811

nonisolated(unsafe) let ez = Eulerziegel(a: 1_000_000)

struct Eulerziegel_ArrayPerform_1_Tests {

	// New min: 0.412
	// Old min: 2.794
	@Test func testCalcTriplets() throws {
		ez.calcTriplets()
	}

	// min: 4.965

	@Test func testCalcScalars() throws {
		ez.calcScalars()
	}

	// min: 4.965
	@Test func testCalcBricks() throws {
		ez.calcBricks()
	}

	// min: 2.176
	@Test func testPrintEZ() throws {
		print(ez)
	}

}

struct Eulerziegel_ArrayPerform_Q_Tests {

	let end = 1_000_000_000

	@Test func wurzel_1() async throws {
		for i in 1...end {
			let x = Q_rsqrt(Float(i))
		}
	}

	@Test func wurzel_2() async throws {
		for i in 1...end {
			let x = InvSqrt(Float(i))
		}
	}
}
