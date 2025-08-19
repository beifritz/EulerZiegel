import Cocoa
import Foundation

/*
struct PrimitivPythTriple {
    let a, b, c: Int

    init?(a: Int, b: Int) {

        (self.a, self.b) = a < b ? (a, b) : (b, a)

        let sum = Double(a*a + b*b)
        let sq = sqrt(sum)
        let fs = floor(sq)

        self.c = Int(fs)

        guard gcd_varadic(self.a, self.b, self.c) == 1 else {
            return nil
        }

        guard fs == sq else {
            return nil
        }
    }

    init?(m: Int, n: Int) {
        let a = m*m - n*n
        let b = 2 * m*n
        let c = m*m + n*n

        (self.a, self.b) = a < b ? (a, b) : (b, a)
        self.c = c

        guard gcd_varadic(self.a, self.b, self.c) == 1 else {
            return nil
        }
    }

    func scalars(end: Int) -> [(Int, Int, Int)] {
        let myend = end / a
        var result: [(Int, Int, Int)] = []
        for i in 1...myend {
            result.append((a*i, b*i, c*i))
        }
        return result
    }
}

let end = 1000
var arr1: [PrimitivPythTriple] = []
var arr2: [PrimitivPythTriple] = []

/*
for i in 3..<end {
    for j in (i+1)...end {
        if let pyth = PrimitivPythTriple(a: i, b: j) {
            arr1.append(pyth)
        }
    }
}
 */

let myend = Int(sqrt(Double(end)))+4
var skipcnt = 0
for m in 2...myend {
    for n in 1..<m {
        if let pyth = PrimitivPythTriple(m: m, n: n) {
            if pyth.a < end && pyth.b <= end {
                arr2.append(pyth)
            } else {
                skipcnt += 1
            }
        }

    }
}
print("skipcnt:", skipcnt)

arr1.sort(by: {$0.a < $1.a}  )
arr2.sort(by: {$0.a < $1.a}  )



for el in arr1 {
    print(el.a, el.b, el.c)
}
print("count1:", arr1.count)

for el in arr2 {
    print(el.a, el.b, el.c)
}
print("count2:", arr2.count)

var all: [(Int, Int)] = []
for e1 in arr2 {
    for e2 in e1.scalars(end: end) {
        let ab = (e2.0, e2.1)
        all.append(ab)
    }
}
all.sort(by: {$0.0 < $1.0})

for el in all {
    print(el)
}
print("count3:", all.count)

*/

/*
let (a, b, c) = (44, 117, 240)
let gab = gcd(a, b)
let gac = gcd(a, c)
let gcb = gcd(c, b)

let (x, y) = (b/gcb, c/gcb)
let z = sqrt(Double(x*x + y*y))
print(a,b,c)
print(x,y,z)
*/

//let ab = [44, 117]
//let cs = [240, 444]
////let s = Array(zip(ab, cs))
////print(ab, s)
//
//let abcs = ab + cs
//
//let x = 1
//let r = abcs[x]
//let s = abcs[-2]

struct AB: Sequence, IteratorProtocol {

	var m, n: Int
	let end, delta: Int
	let nStart: Int

	init(start: Int, end: Int, delta: Int) {
		self.m = start
		self.n = (m & 1) == 0 ? 1 : 2
		self.nStart = self.n
		self.end = end
		self.delta = delta
	}

	mutating func next() -> (a: Int, b: Int, c: Int)? {

		var a = m * m - n * n
		var b = 2 * m * n
		let c = m * m + n * n

		repeat {

			guard m <= end else {
				return nil
			}

			if n + 2 < m {
				n += 2
			} else {
				m += delta
				n = nStart
			}

		} while 1 < gcd(m, n)

		if a > b {
			swap(&a, &b)
		}

		return (a, b, c)
	}

}

let euklid = AB(start: 2, end: 8, delta: 1)
let s = euklid.sorted(by: {
	if $0.0 < $1.0 {
		return true
	} else {
		return $0.1 < $1.1
	}
})
for i in s {
	print(i)
}
