//
//  Extentions.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

extension Double {
	var isInt: Bool { floor(self) == self }
}

extension BinaryInteger {

	var frm: String {

		let formatter = NumberFormatter()
		formatter.groupingSeparator = "_"
		//formatter.locale = Locale(identifier: "en_US")
		formatter.numberStyle = .decimal

		return formatter.string(for: self) ?? "\(self)"
	}

	var toDouble: Double {
		Double(self)
	}

	func square() -> UInt128 {
		let i = UInt128(self)
		return i * i
	}

	func squareRoot() -> Double {
		return _math.sqrt(self.toDouble)
	}

	func squareRoot() -> Self {
		let num: Double = squareRoot()
		return Self(num)
	}

	func squareRoot() -> Bool {
		let num: Double = squareRoot()
		return num.isInt
	}

	func squareRoot() -> Self? {
		let num: Double = squareRoot()
		guard num.isInt else {
			return nil
		}
		return Self(num)
	}

	func sqrtQ(_ pass: Double = 0.0000001)-> Double {
		let dbl = Double(self)
		var x1:Double = (dbl * 1.0) / 2
		var x2:Double = (x1 + (dbl / x1)) / 2
		while(abs(x1 - x2) >= pass){
			x1 = x2
			x2 = (x1 + (dbl / x1)) / 2
		}
		return x2
	}

}
