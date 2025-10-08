//
//  Triplet.swift
//  EulerCore
//
//  Created by Fritz Chen on 08.10.25.
//

public struct Triplet: Hashable, Sendable {

	public let a: Int
    public let b: Int
    public let c: Int   // hypotenuse
	public let high, low: Int // katheten

	public init(a: Int, b: Int, c: Int) {
		// wir normalisieren auf a >= b >= c
		let sorted = [a,b,c].sorted(by: >)
		self.a = sorted[0]
		self.b = sorted[1]
		self.c = sorted[2]
		self.high = self.a
		self.low = self.b
	}

}
