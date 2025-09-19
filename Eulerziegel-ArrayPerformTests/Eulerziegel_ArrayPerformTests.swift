//
//  Eulerziegel_ArrayPerformTests.swift
//  Eulerziegel-ArrayPerformTests
//
//  Created by Fritz Chen on 03.09.25.
//

import XCTest

final class Eulerziegel_ArrayPerformTests: XCTestCase {

	static let ez = Eulerziegel(100_000)

//	override init() {
//		ez = Eulerziegel(1_000_000)
//		super.init()
//	}

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testPerformance_1_Triplets() throws {

		measure {
			Self.ez.resetTriplets()
			Self.ez.calcTriplets()
        }

		//print("***1***\n\(ez)")
    }

	func testPerformance_2_Scalars() throws {

		Self.ez.calcTriplets()

		measure {
			Self.ez.resetScalars()
			Self.ez.calcScalars()
		}

		//print("***2***\n\(ez)")
	}

	func testPerformance_3_Bricks() throws {

		measure {
			Self.ez.resetBricks()
			Self.ez.calcBricks()
		}

		//print("***3***\n\(ez)")
	}

}
