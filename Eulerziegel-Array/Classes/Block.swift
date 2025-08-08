//
//  Block.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

// PythTriangle

//typealias Blocks = [Block]

import Foundation


struct Block {
    
    typealias Point2D = (a: GanzZahl, b: GanzZahl)
    typealias GanzZahl = Int
    typealias SideType = Side
    
    let a: GanzZahl
    let maxScalar: GanzZahl
    var bSides: [SideType] = []
    
    var sidesB: [GanzZahl] {
        bSides.map(\.side)
    }
    
    func findc(_ b: Block) -> [GanzZahl] {
        
        var result: [GanzZahl] = []
        let cSides = b.bSides
        
        for bSide in bSides {
            for cSide in cSides {
                if bSide.side == cSide.side {
                    result.append(cSide.side)
                }
            }
        }
        
        return result
        
//        bSides.filter( {
//            a in
//            b.bSides.contains(where: {
//                b in
//                a.side == b.side
//            })
//        } ).map(\.side)

    }
    
    var noEmpty: Bool {
        !bSides.isEmpty
    }
    
    var maxValue: GanzZahl {
        bSides.max()?.side ?? 0
    }
    
    var countScalarsNO: Int {
        bSides.count(where: {$0.scalar == false})
    }
    
    var countScalarsYES: Int {
        bSides.count(where: {$0.scalar == true})
    }
    
    init(_ a: GanzZahl, _ end: GanzZahl) {
        self.maxScalar = a == 0 ? 0 : end / a
        self.a = a
    }
    
    mutating func add(_ b: SideType) {
        
        //if !bSides.contains(b) {
            /*
             guard let b = Triplet(a, b)?.b else {
             return
             }
             */
            //let s = gcd(a, b.b)
            bSides.append(b)
            //bSides += [b]
        //}
    }
    
    mutating func sort() {
        let uniq = Set(bSides)
        let sides = uniq.sorted(by: <)
        bSides = sides
    }
    
    var scalars: [Point2D] {
        
        guard maxScalar > 1 else {
            return []
        }
        
        var result: [Point2D] = []
        
        for s in 2...maxScalar {
            let sa = s * a
            for b in bSides  {
                let n = (sa, s * b.side)
                result.append(n)
            }
        }
        
        return result
    }
}
