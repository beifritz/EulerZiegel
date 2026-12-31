// Variante C2 in Swift, Zeile für Zeile nach flaeche.cpp übertragen, für den Sprachvergleich.
// Gleiche Schritte, Zähler und Ausgabe; feste Listen als InlineArray, Arithmetik mit
// Überlaufprüfung wie in Swift üblich.
import Foundation

/// Primitives Kathetenpaar; Primfaktoren beider Katheten im gemeinsamen Vorrat
/// (je Eintrag p<<5 | Exponent): erst big, dann small.
struct Prim {
    var big: UInt32, small: UInt32, off: UInt32 = 0, nb: UInt8 = 0, ns: UInt8 = 0
}

/// Kleinste Primfaktoren bis n, 0 für Primzahlen.
func sieve(_ n: Int) -> [UInt32] {
    var spf = [UInt32](repeating: 0, count: n + 1)
    var p = 2
    while p * p <= n {
        if spf[p] == 0 {
            var j = p * p
            while j <= n {
                if spf[j] == 0 { spf[j] = UInt32(p) }
                j += p
            }
        }
        p += 1
    }
    return spf
}

struct PK { var p: UInt32, k: Int }
struct Factors {
    var f = InlineArray<12, PK>(repeating: PK(p: 0, k: 0))
    var n = 0
    init(_ value: Int, _ spf: [UInt32]) {
        var m = value
        while m > 1 {
            let p = spf[m] != 0 ? spf[m] : UInt32(m)
            var k = 0
            repeat { m /= Int(p); k += 1 } while m % Int(p) == 0
            f[n] = PK(p: p, k: k); n += 1
        }
    }
    init(_ pool: UnsafeBufferPointer<UInt32>, _ offset: Int, _ count: Int) {
        while n < count {
            let x = pool[offset + n]
            f[n] = PK(p: x >> 5, k: Int(x & 31)); n += 1
        }
    }
}

struct Factor { var p: Int, power: Int, shared: Bool }
/// Exponenten von N = (b/2)² bzw. b², gemeinsame Primzahlen mit k nur 0 oder voll.
struct Plan {
    var f = InlineArray<12, Factor>(repeating: Factor(p: 0, power: 0, shared: false))
    var n = 0, cost = 1
    init(_ B: borrowing Factors, _ K: borrowing Factors, _ even: Bool) {
        // Aufsteigend mischen; UInt32.max markiert das Ende einer Liste.
        // Ohne || und &&: deren rechte Seite ist eine Autoclosure.
        var i = 0, j = 0
        while true {
            let bp = i < B.n ? B.f[i].p : UInt32.max, kp = j < K.n ? K.f[j].p : UInt32.max
            let p = min(bp, kp)
            if p == UInt32.max { break }
            var e = 0, shared = false
            if bp == p { e += B.f[i].k; i += 1 }
            if kp == p { e += K.f[j].k; j += 1; shared = true }
            if p == 2 { if even { e -= 1 } }        // b/2
            if e == 0 { continue }
            var q = 1
            for _ in 0..<(2 * e) { q &*= Int(p) }      // q ≤ N, kein Überlauf
            f[n] = Factor(p: Int(p), power: q, shared: shared); n += 1
            cost *= shared ? 2 : 2 * e + 1
        }
    }
}

struct Run {
    var output: [[Int]]? = nil
    var faces = 0, choices = 0, checks = 0, found = 0
    var caseFaces = [0, 0], caseChoices = [0, 0], caseChecks = [0, 0], caseFound = [0, 0]
    var a = 0, b = 0, other = 0, limit = 0, even = false, sym = false

    /// d*e = N. Noch nicht verteilte Potenzen stecken in e (Produkt free).
    /// sym: eine gemeinsame Primzahl liegt fest in e; c = |e − d|. Sonst gilt d < e.
    mutating func walk(_ plan: Plan, _ i: Int, _ d: Int, _ e: Int, _ free: Int) {
        if sym {
            if d - e >= limit || e / free - d * free >= limit { return }
        } else if d >= e || e / free - d * free >= limit { return }
        if i == 0 {
            if d == e { return }
            checks += 1
            let g = d < e ? e - d : d - e, c = even ? g : g / 2, s = other + c * c
            var h = Int(Double(s).squareRoot())
            while h * h > s { h -= 1 }
            while (h + 1) * (h + 1) <= s { h += 1 }
            if h * h == s {
                found += 1
                if output != nil { output!.append([a, b, c].sorted(by: >)) }
            }
            return
        }
        let factor = plan.f[i - 1]
        let rest = free / factor.power
        walk(plan, i - 1, d, e, rest)
        if factor.shared {
            walk(plan, i - 1, d * factor.power, e / factor.power, rest)
        } else {
            var t = factor.power
            while t > 1 {
                walk(plan, i - 1, d * t, e / t, rest)
                t /= factor.p
            }
        }
    }

    /// c ist Partner von a und von b; zerlegt wird die Seite mit weniger Kandidaten.
    mutating func face(_ k: Int, _ pr: Prim, _ fb: Factors, _ fs: Factors, _ spf: [UInt32]) {
        let aEven = k % 4 == 0
        if !aEven && !(k % 2 == 1 && pr.big % 2 == 1) { return }
        faces += 1
        a = k * Int(pr.big); b = k * Int(pr.small)
        let fk = Factors(k, spf)
        let pa = Plan(fb, fk, a % 2 == 0), pb = Plan(fs, fk, b % 2 == 0)
        let useA = pa.cost < pb.cost
        var pl = useA ? pa : pb
        let x = useA ? a : b
        even = x % 2 == 0; other = useA ? b * b : a * a
        choices += pl.cost
        let c0 = checks, f0 = found, cs = aEven ? 0 : 1
        caseFaces[cs] += 1; caseChoices[cs] += pl.cost
        let N = even ? (x / 2) * (x / 2) : x * x
        let bound = aEven ? a : b                    // c < a bzw. c < b
        limit = even ? bound : 2 * bound
        var free = N; sym = false
        for j in 0..<pl.n where pl.f[j].shared {
            free /= pl.f[j].power; sym = true
            for s in j..<(pl.n - 1) { pl.f[s] = pl.f[s + 1] }
            pl.n -= 1
            break
        }
        walk(pl, pl.n, 1, N, free)
        caseChecks[cs] += checks - c0; caseFound[cs] += found - f0
    }
}

/// Global vorbereitet: alle primitiven Paare mit größerer Kathete bis X, nach big sortiert,
/// mit den Primfaktoren beider Katheten.
struct Prepared { var v: [Prim] = [], pool: [UInt32] = [] }
func prims(_ X: Int, _ spf: [UInt32]) -> Prepared {
    var r = Prepared()
    var m = 2
    while m * m <= 2 * X {
        var n = 1 + m % 2
        while n < m {
            let o = m * m - n * n, e = 2 * m * n
            if max(o, e) > X { if o < e { break } else { n += 2; continue } }
            var x = m, y = n
            while y != 0 { (x, y) = (y, x % y) }
            if x == 1 { r.v.append(Prim(big: UInt32(max(o, e)), small: UInt32(min(o, e)))) }
            n += 2
        }
        m += 1
    }
    r.v.sort { $0.big < $1.big }
    for i in r.v.indices {
        r.v[i].off = UInt32(r.pool.count)
        let fb = Factors(Int(r.v[i].big), spf), fs = Factors(Int(r.v[i].small), spf)
        for j in 0..<fb.n { r.pool.append(fb.f[j].p << 5 | UInt32(fb.f[j].k)) }
        for j in 0..<fs.n { r.pool.append(fs.f[j].p << 5 | UInt32(fs.f[j].k)) }
        r.v[i].nb = UInt8(fb.n); r.v[i].ns = UInt8(fs.n)
    }
    return r
}

/// Alle Flächen (k*big, k*small) mit k*big in [L,U].
func scanPackage(_ L: Int, _ U: Int, _ P: Prepared, _ spf: [UInt32], _ r: inout Run) {
    let v = P.v
    P.pool.withUnsafeBufferPointer { pool in
        func fb(_ pr: Prim) -> Factors { Factors(pool, Int(pr.off), Int(pr.nb)) }
        func fs(_ pr: Prim) -> Factors { Factors(pool, Int(pr.off) + Int(pr.nb), Int(pr.ns)) }
        let cut = max(4, Int(Double(U).squareRoot()))
        // Kleine big: alle Paare direkt, k aus dem Bereich.
        var idx = 0
        while idx < v.count && Int(v[idx].big) <= cut {
            let pr = v[idx]; idx += 1
            let k0 = (L + Int(pr.big) - 1) / Int(pr.big), k1 = U / Int(pr.big)
            if k0 > k1 { continue }
            let b = fb(pr), s = fs(pr)
            for k in k0...k1 { r.face(k, pr, b, s, spf) }
        }
        // Große big: je k die passenden Paare per Binärsuche.
        var k = 1
        while k * cut < U {
            defer { k += 1 }
            let lo = max(cut + 1, (L + k - 1) / k), hi = U / k
            if lo > hi { continue }
            var low = 0, high = v.count
            while low < high {
                let mid = (low + high) / 2
                if Int(v[mid].big) < lo { low = mid + 1 } else { high = mid }
            }
            var it = low
            while it < v.count && Int(v[it].big) <= hi {
                let pr = v[it]; it += 1
                if k % 4 == 2 || (k % 4 != 0 && pr.big % 2 == 0) { continue }
                r.face(k, pr, fb(pr), fs(pr), spf)
            }
        }
    }
}

func seconds(since start: UInt64) -> Double {
    Double(DispatchTime.now().uptimeNanoseconds - start) / 1e9
}

let args = CommandLine.arguments
if args.count == 3 && args[1] == "--all" {
    guard let X = Int(args[2]), X >= 1, X <= 100_000_000 else { exit(2) }
    let spf = sieve(X), v = prims(X, spf)
    var r = Run(); r.output = []
    scanPackage(1, X, v, spf, &r)
    var out = "a\tb\tc\n"
    for t in r.output!.sorted(by: { $0.lexicographicallyPrecedes($1) }) { out += "\(t[0])\t\(t[1])\t\(t[2])\n" }
    FileHandle.standardOutput.write(out.data(using: .utf8)!)
} else {
    // X: Anzahl, Flächen, Kandidaten, Quadrattests, Vorbereitung s, gesamt s.
    for arg in args.dropFirst() {
        guard let X = Int(arg), X >= 1, X <= 100_000_000 else { exit(2) }
        let s0 = DispatchTime.now().uptimeNanoseconds
        let spf = sieve(X), v = prims(X, spf)
        let prep = seconds(since: s0)
        var r = Run()
        scanPackage(1, X, v, spf, &r)
        print(X, r.found, r.faces, r.choices, r.checks, prep, seconds(since: s0))
        for c in 0..<2 {
            FileHandle.standardError.write("\(c == 1 ? "  a ungerade: " : "  a gerade:   ")\(r.caseFound[c]) Ziegel, \(r.caseFaces[c]) Flächen, \(r.caseChoices[c]) Kandidaten, \(r.caseChecks[c]) Quadrattests\n".data(using: .utf8)!)
        }
    }
}
