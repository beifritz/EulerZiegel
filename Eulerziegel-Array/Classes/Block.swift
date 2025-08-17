//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

struct Block: CustomStringConvertible {

	typealias Point2DScalar = (a: GanzZahl, b: GanzZahl, s: GanzZahl)
		//	typealias Point2D = (a: GanzZahl, b: GanzZahl)
	typealias GanzZahl = Int

	let a: Side
	var bSides = Set<Side>()

	var description: String {
		let aWithSuffix = "\(a)"
		let bWithSuffix = "\(bSides)"
		return "Block(a: \(aWithSuffix), bSides: \(bWithSuffix)"
	}

	var noEmpty: Bool {
		!bSides.isEmpty
	}

	var maxValue: GanzZahl {
		bSides.map(\.side).max() ?? 0
	}

	var countScalarsNO: Int {
		bSides.count(where: { $0.isScalar == false })
	}

	var countScalarsYES: Int {
		bSides.count(where: { $0.isScalar == true })
	}

}
