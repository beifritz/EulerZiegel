//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation


struct Block {

    typealias Point2D = (a: GanzZahl, b: GanzZahl)
    typealias GanzZahl = Int
    typealias SideType = GanzZahl

    let a: GanzZahl
    var maxScalar: GanzZahl = 0
    var bSides = Set<SideType>()
     
    var noEmpty: Bool {
        !bSides.isEmpty
    }
    
    var maxValue: GanzZahl {
        bSides.max() ?? 0
    }
    
    var countScalarsNO: Int {
        bSides.count(where: {gcd($0, a).isScalar == false})
    }
    
    var countScalarsYES: Int {
        bSides.count(where: {gcd($0, a).isScalar == true})
    }
    
    mutating func setMaxScalar(_ a: GanzZahl) {
        
        guard maxScalar == 0 else {
            return
        }
        
        guard a != 0 else {
            return
        }
        
        maxScalar = a
    }
    
    var scalars: [Point2D] {
        
        guard maxScalar > 1 else {
            return []
        }
        
        var result: [Point2D] = []
        
        for s in 2...maxScalar {
            let sa = s * a
            for b in bSides  {
                let sb = s * b
                result.append((sa, sb))
            }
        }
        
        return result
    }
}
