//
//  Triplet.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//


import Foundation

extension KommaZahl {
    func toInt() -> GanzZahl {
        return GanzZahl(self)
    }
}

extension GanzZahl {
    func toDecimal() -> KommaZahl {
        KommaZahl(self)
    }
}

extension Sequence where Iterator.Element == Int {

    var product: Int {
        var total: Int = 1
        for item in self {

            total *= item

        }
        return total
    }

    var sum: Int {
        var total: Int = 0
        for item in self {
            total += item
        }
        return total
    }
}

//class Triplet : Hashable, CustomStringConvertible {
class Triplet : CustomStringConvertible {

    var description: String {
        let result: (a: GanzZahl, b: GanzZahl, c: GanzZahl, s:GanzZahl) = (a, b, c, scalar)
        return "\(result)"
    }
    
    static func == (lhs: Triplet, rhs: Triplet) -> Bool {
        return lhs.a == rhs.a && lhs.b == rhs.b && lhs.c == rhs.c
    }

    static func < (lhs: Triplet, rhs: Triplet) -> Bool {
        return lhs.a < rhs.a && lhs.b < rhs.b
    }
    
//    static func > (lhs: Triplet, rhs: Triplet) -> Bool {
//        return !(lhs < rhs)
//    }

//    func hash(into hasher: inout Hasher) {
//        hasher.combine(a)
//        hasher.combine(b)
//        hasher.combine(c)
//    }

    let a, b, c, scalar: GanzZahl
    
    convenience init?(_ a: GanzZahl, _ b: GanzZahl) {
        let ctmp = sqrt(KommaZahl(a*a + b*b))
        guard ctmp.isInt else {
            return nil
        }
        let c = GanzZahl(ctmp)
        self.init(a, b, c)
    }

    init?(_ num1: GanzZahl, _ num2: GanzZahl, _ num3: GanzZahl) {
        let n = [num1, num2, num3].sorted()
        
        (a, b, c) = (n[0], n[1], n[2])
        scalar = gcd_varadic(a, b, c)
        
        guard isPythagorean else {
            return nil
        }

    }

    var isPythagorean: Bool {

        let (aSquared, bSquared, cSquared) = (a * a, b * b, c * c)

        return aSquared + bSquared == cSquared
    }

//    static func Where(_ start: Int = 1, maxFactor: Int, sum: Int? = nil) -> [[Int]] {
//
//        var result = [[Int]]()
//        var dupeTracker = Set<Int>()
//
//        for i in (start...maxFactor) {
//            for j in (start...maxFactor) {
//                for k in (start...maxFactor) {
//
//                    var intArray = [Int]()
//                    intArray.append(i)
//                    intArray.append(j)
//                    intArray.append(k)
//                    intArray.sort()
//
//                    if let sum = sum {
//                        if intArray.sum != sum {
//                            continue
//                        }
//                    }
//
//                    if Triplet(GanzZahl(i), GanzZahl(j), GanzZahl(k))?.isPythagorean ?? false {
//                        let product = intArray.product
//                        if dupeTracker.insert(product).inserted {
//                            result.append(intArray)
//                        }
//                    }
//                }
//            }
//        }
//
//        return result
//    }
}
