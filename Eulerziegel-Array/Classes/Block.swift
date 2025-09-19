//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

struct Block: CustomStringConvertible, Equatable, Hashable {

	typealias Point2DScalar = (a: Int, b: Int, s: Int)
	let a: Edge
	var bEdges: Set<Edge> = []

	var description: String {
		"Block(a: \(a), bEdges: [\(bEdges.map { String(describing: $0) }.joined(separator: ", "))], maxValue: \(maxValue), scalarsYES: \(countScalarsYES), scalarsNO: \(countScalarsNO))"
	}

	var hasEdges: Bool { !bEdges.isEmpty }

	var maxValue: Int {
		bEdges.map(\.length).max() ?? 0
	}

	var countScalarsNO: Int {
		bEdges.count(where: { $0.scalar == false })
	}

	var countScalarsYES: Int {
		bEdges.count(where: { $0.scalar })
	}

	init(a: Edge, bEdges: Set<Edge> = []) {
		self.a = a
		self.bEdges = bEdges
	}

}
