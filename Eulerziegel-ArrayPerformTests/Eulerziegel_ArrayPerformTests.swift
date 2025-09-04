//
//  Eulerziegel_ArrayPerformTests.swift
//  Eulerziegel-ArrayPerformTests
//
//  Created by Fritz Chen on 03.09.25.
//

import XCTest

final class Eulerziegel_ArrayPerformTests: XCTestCase {

	let ez: Eulerziegel

	override init() {
		ez = Eulerziegel(a: 10_000_000)
		super.init()
	}

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testPerformance_1_Triplets() throws {


		measure {
			//ez.resetTriplets()
			ez.calcTriplets()
        }

		//print("***1***\n\(ez)")
    }

	func testPerformance_2_Scalars() throws {

		//let ez = Eulerziegel(a: 3_000_000)

		ez.calcTriplets()

		measure {
			//ez.resetScalars()
			ez.calcScalars()
		}

		//print("***2***\n\(ez)")
	}

	func testPerformance_3_Bricks() throws {

		//let ez = Eulerziegel(a: 500_000)

		//ez.calcTriplets()
		//ez.calcScalars()

		measure {
			// Dz.resetBricks()
			ez.calcBricks()
		}

		//print("***3***\n\(ez)")
	}

}
