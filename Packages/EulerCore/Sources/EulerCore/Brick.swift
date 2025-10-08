//
//  Triplet.swift
//  EulerCore
//
//  Created by Fritz Chen on 05.10.25.
//

import Foundation

public struct Brick: Hashable, Sendable {

	public let a: Int   // längste Kante
    public let b: Int
    public let c: Int   // kürzeste Kante

    public init(a: Int, b: Int, c: Int) {
        // wir normalisieren auf a >= b >= c
        let sorted = [a,b,c].sorted(by: >)
        self.a = sorted[0]
        self.b = sorted[1]
        self.c = sorted[2]
    }

    public var description: String {
        "Brick(a:\(a), b:\(b), c:\(c))"
    }
}

