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
    typealias SideType = GanzZahl

//    struct Side: Comparable, CustomStringConvertible, Hashable {
//        
//        let side: GanzZahl
////        let scalar: Bool
//
//        var description: String {
//            "\(side)" // \(scalar ? "s" : "p")"
//        }
//        
//        static func < (lhs: Self, rhs: Self) -> Bool {
//            lhs.side < rhs.side
//        }
//        
////        static func == (lhs: Self, rhs: Self) -> Bool {
////            lhs.side == rhs.side
////        }
//    
////        func hash(into hasher: inout Hasher) {
////            hasher.combine(side)
////        }
//
//    }

    let a: GanzZahl
    var maxScalar: GanzZahl = 0
    var bSides = Set<SideType>()
    
//    var sidesB: [GanzZahl] {
//        bSides.map(\.side)
//    }
    
//    func findc(_ b: Block) -> [GanzZahl] {
//        
//        let cSides = b.bSides
//        let result = bSides.intersection(cSides)
//        
//        var result: [GanzZahl] = []
//        let cSides = b.bSides
//        
//        for bSide in bSides {
//            for cSide in cSides {
//                if bSide.side == cSide.side {
//                    result.append(cSide.side)
//                }
//            }
//        }
//        
//        return result.map(\.side)
//        
//        bSides.filter( {
//            a in
//            b.bSides.contains(where: {
//                b in
//                a.side == b.side
//            })
//        } ).map(\.side)
//
//    }
    
    var noEmpty: Bool {
        !bSides.isEmpty
    }
    
    var maxValue: GanzZahl {
        bSides.max() ?? 0
    }
    
    var countScalarsNO: Int {
        bSides.count(where: {gcd($0, a).isScalar == true})
    }
    
    var countScalarsYES: Int {
        bSides.count(where: {gcd($0, a).isScalar == false})
    }
    
//    init(_ a: GanzZahl) {
//        self.a = a
//    }
    
//    init(_ a: GanzZahl, _ end: GanzZahl) {
//        self.maxScalar = a == 0 ? 0 : end / a
//        self.a = a
//    }
    
//    mutating func add(_ b: SideType) {
//        
//        //if !bSides.contains(b) {
//            /*
//             guard let b = Triplet(a, b)?.b else {
//             return
//             }
//             */
//            //let s = gcd(a, b.b)
////            bSides.append(b)
//            //bSides += [b]
//        //}
//        
//        bSides.insert(b)
//    }
    
    mutating func setMaxScalar(_ a: GanzZahl) {
        
        guard maxScalar == 0 else {
            return
        }
        
        guard a != 0 else {
            return
        }
        
        maxScalar = a
    }
    
//    mutating func sort() {
////        let uniq = Set(bSides)
////        let sides = uniq.sorted(by: <)
////        bSides = sides
//    }
//    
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
