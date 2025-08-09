//
//  GDC.swift
//  EulerZiegel
//
//  Created by [VI] Irrgang on 19.01.22.
//

import Foundation
    
func gcd_varadic( _ a: Int, _ b: Int...) -> Int {
    var x = a
    b.forEach { y in x = gcd(x, y) }
    return x
}

/// Recursive approach based on the Euclidean algorithm.
///
/// - Parameter m: First natural number
/// - Parameter n: Second natural number
/// - Returns: The natural gcd of m and n.
/// - Note: The recursive version makes only tail recursive calls.
/// Most compilers for imperative languages do not optimize these.
/// The swift compiler as well as the obj-c compiler is able to do
/// optimizations for tail recursive calls, even though it still ends
/// up to be the same in terms of complexity. That said, tail call
/// elimination is not mutually exclusive to recursion.
func gcd(_ m: Int, _ n: Int) -> Int {
    let r: Int = m % n
    if r != 0 {
        return gcd(n, r)
    } else {
        return n
    }
}

func gcdIsScalar(_ m: Int, _ n: Int) -> Bool {
    gcd(m, n) == 1
}
