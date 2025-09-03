//
//  Eulerziegel.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 14.07.25.
//

import Foundation

typealias GanzZahl = Int
typealias KommaZahl = Double

class Eulerziegel: CustomStringConvertible {

	var description: String {
		"\(_blocks)\n\(_bricks)"
	}

	private var _bricks = Bricks()
	private var _blocks: Blocks
	private var _triplets: Int = 0

	var blocks: Blocks.DataType {
		_blocks.all
	}

	var bricks: [Brick] {
		_bricks.get(showScalars: false)
	}

	init(a: GanzZahl) {
		self._blocks = Blocks(a: a)
	}

	init(m: GanzZahl) {
		self._blocks = Blocks(m: m)
	}

	func calcBlocks() {
		calc()
		addScalars()
	}

	func calc() {
		// _blocks.calc()
		_blocks.createTriplets()
	}
	func addScalars() {
		_blocks.addScalars()
	}

	func calcBricks() {
		for (a, b, c) in _blocks.bricks {
			if let brick = Brick(a, b, c) {
				_bricks.add(brick)
			}
		}
	}
}
