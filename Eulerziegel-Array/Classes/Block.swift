//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

struct Block: CustomStringConvertible {

	typealias Point2DScalar = (a: GanzZahl, b: GanzZahl, s: GanzZahl)
	typealias Point2D = (a: GanzZahl, b: GanzZahl)
	typealias GanzZahl = Int
	typealias SideType = Side

	let a: GanzZahl
	var maxScalar: GanzZahl = 0
	var bSides = Set<SideType>()
	var incNoScalar: GanzZahl = 0

	var description: String {
		let aWithSuffix = "\(a)\(maxScalar == 0 ? " " : "*")"
		let bWithSuffix = bSides.sorted().map(
			{ "\($0)\($0.side.isScalar ? "" : "*")"
			} )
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

	mutating func setMaxScalar(_ a: GanzZahl) {

		guard maxScalar == 0 else {
			return
		}

		guard a != 0 else {
			return
		}

		maxScalar = a
		incNoScalar = 1
	}

	var scalars: [Point2DScalar] {

		guard maxScalar > 1 else {
			return []
		}

		var result: [Point2DScalar] = []

		for s in 2...maxScalar {
			let sa = s * a
			for b in bSides {
				let sb = s * b.side
				result.append((sa, sb, s))
			}
		}

		return result
	}
}
