
import Foundation

public struct Brick: Hashable, CustomStringConvertible {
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

public struct Triplet: Hashable {
    public let x: Int
    public let y: Int
    public let z: Int   // hypotenuse
}
