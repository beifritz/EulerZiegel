//
//  Side.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 07.08.25.
//


struct Side: Comparable, CustomStringConvertible, Hashable {
    
    let side: Block.GanzZahl
    let scalar: Bool

    var description: String {
        "\(side)\(scalar ? "" : "*")"
    }
    
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.side < rhs.side
    }
    
}
