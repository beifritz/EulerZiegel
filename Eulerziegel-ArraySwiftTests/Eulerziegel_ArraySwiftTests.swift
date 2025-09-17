//
//  Eulerziegel_ArraySwiftTests.swift
//  Eulerziegel-ArraySwiftTests
//
//  Created by Fritz Chen on 15.07.25.
//

import Foundation
import Testing

let e: Int = 10_000
let end: Int = (e / 2).squareRoot()

fileprivate extension Eulerziegel {
	static var triplets = Triplets()
	static var tlock = false
	static let shared = Eulerziegel(0)
}


typealias ARGS = (end: Int, cnt: Int)

let argsA: [ARGS] = [
	(1_000, 5),
	(10_000, 19),
	(100_000, 61),
	(1_000_000, 226),
]

let argsM: [ARGS] = [
	(22, 5),
	(71, 19),
	(224, 61),
	(707, 226),
]

let argsBlocks: [ARGS] = [
	(1_000_000, 10)
]

struct Eulerziegel_ArraySwiftTests {

	private func calc(_ ez: Eulerziegel, cnt: Int) {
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
	@Test("Calc A", arguments: argsA)
	func testCalcA(_ i: ARGS) async throws {

		let ez: Eulerziegel
		ez = Eulerziegel(i.end)
		calc(ez, cnt: i.cnt)
//		for el in ez.triplets {
//			while Eulerziegel.tlock { sleep(1) }
//			Eulerziegel.tlock.toggle()
//			Eulerziegel.triplets.add(el)
//			Eulerziegel.tlock.toggle()
//
//		}


	}

	// min: 4.112 seconds
	@Test(
		"Class Blocks No Scalars",
		arguments: argsBlocks
	)
	func testClassBlocksNoScalars(_ i: ARGS) async throws {
		let end = i.end * i.cnt
		let ez = Eulerziegel(end)

		ez.calcTriplets()
	}

	// min: 3.173
	@Test(
		"Class Blocks With Scalars",
		.timeLimit(.minutes(1)),
		arguments: argsBlocks
	)
	func testClassBlocksWithScalars(_ i: ARGS) async throws {
		let ez = Eulerziegel(i.end)

		ez.calcTriplets()
		ez.calcScalars()

	}

}

