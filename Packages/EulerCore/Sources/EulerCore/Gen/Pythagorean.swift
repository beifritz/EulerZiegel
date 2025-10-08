
import Foundation

/// Cache für Pythagoräische Tripel bis zu einer Katheten-Obergrenze.
/// Beinhaltet primitive UND skalierte Tripel.
public final class TripCache {
	// muss weg, mal sehen - nonisolated(unsafe)
	nonisolated(unsafe) public static let shared = TripCache()
    private init() {}

    private var builtUpTo: Int = 0
    private(set) public var triplets: [Triplet] = []

    public var stats: String {
        "limit=\(builtUpTo), count=\(triplets.count)"
    }

    /// Erzeugt (m^2 - n^2, 2mn, m^2 + n^2) und skaliert diese hoch,
    /// solange max(x,y) <= legLimit.
    public func ensure(legLimit: Int) {
        if legLimit <= builtUpTo { return }
        triplets.removeAll(keepingCapacity: true)

        let L = legLimit
        if L < 5 { builtUpTo = L; return }

        var results: [Triplet] = []
        var m = 2
        while true {
            let m2 = m*m
            var n = 1
            var any = false
            while n < m {
                // m,n koprim und unterschiedliche Parität -> primitiver Kern
                if ((m - n) & 1) == 1 && gcd(m, n) == 1 {
                    let a = m2 - n*n       // ungerade
                    let b = 2*m*n          // gerade
                    let c = m2 + n*n       // ungerade
                    // primitive erstes Tripel
                    var k = 1
                    while true {
                        let ak = a*k
                        let bk = b*k
                        let ck = c*k
                        let mx = max(ak,bk)
                        if mx > L { break }
						results.append(Triplet(a: ak, b: bk, c: ck))
                        any = true
                        k &+= 1
                    }
                }
                n &+= 1
            }
            if !any && (m * m) > 2*L {
                // Heuristischer Abbruch, wenn keine Scales mehr innerhalb Limit fallen
                break
            }
            m &+= 1
        }
        self.triplets = results
        self.builtUpTo = L
    }
}

//@inline(__always) func gcd(_ a0: Int, _ b0: Int) -> Int {
//    var a = a0, b = b0
//    while b != 0 { (a, b) = (b, a % b) }
//    return abs(a)
//}
