//
//  Extentions.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

extension FloatingPoint {
	var isInt: Bool {
		floor(self) == self
	}

	func squareRoot() -> Self {
		_math.sqrt(self)
	}
}

extension BinaryInteger {

	var frm: String {

		let formatter = NumberFormatter()
		formatter.groupingSeparator = "_"
		//formatter.locale = Locale(identifier: "en_US")
		formatter.numberStyle = .decimal

		return formatter.string(for: self) ?? "\(self)"
	}

	var isScalar: Bool {
		self != 1
	}

	var toDouble: Double {
		Double(self)
	}

	func square<T>() -> T where T: BinaryInteger {
		let i = T(self)
		return i * i
	}

	func squareRoot() -> Self {
		let num = KommaZahl(self).squareRoot()
		return Self(num)
	}

	func squareRoot() -> Bool {
		squareRootOnlyInt() == nil ? false :  true
	}

	func squareRootOnlyInt() -> Self? {
		let num = KommaZahl(self).squareRoot()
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
