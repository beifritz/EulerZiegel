//
//  Bricks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 08.08.25.
//

import Foundation

class Bricks: CustomStringConvertible {

	private var _data = Set<Brick>()

	var description: String {
		let (p, s) = (
			_data.count(where: { !$0.scalar.isScalar}),
			_data.count(where: { $0.scalar.isScalar })
		)

		let txt = "\(type(of: self))(Primitive: %@, Scalare: %@)"
		let result = String(format: txt, p.frm, s.frm)

		return result
	}

	func get(showScalars: Bool) -> [Brick] {
		let result: [Brick]

		if showScalars {
			result = Array(_data) //.sorted(by: <)
		} else {
			result = _data.filter({ $0.scalar.isScalar == false }) //.sorted(by: <)
		}

		return result
	}

	func add(_ brick: Brick) {
		_data.insert(brick)
	}

	//    func calc(_ bricks: [Brick]) {
	//        for brick in bricks {
	//            self.add(brick)
	//        }
	//    }

}
