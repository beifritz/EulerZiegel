import Foundation

/// Teilerverfahren: die dritte Kante aus den Teilern eines Kantenquadrats.
enum Divisor {}

extension Divisor {
    /// Direkte Suche über die Fläche jedes Ziegels, die seine größte Kante enthält.
    ///
    /// Jeder primitive Ziegel hat genau eine Fläche `(a, b)` mit größter Kante `a`:
    /// Ist `a` gerade, ist `b` die andere gerade Kante, und die dritte Kante `c` ist
    /// ungerade mit `c < a`. Ist `a` ungerade, ist `b` die größere gerade Kante, und `c`
    /// ist gerade mit `c < b`. Die Fläche ist ein skaliertes primitives Kathetenpaar
    /// `k · (big, small)`; `k ≡ 0 (mod 4)` ergibt den ersten Fall, ungerades `k` mit
    /// ungeradem `big` den zweiten, alle übrigen Flächen gehören zu keinem primitiven Ziegel.
    ///
    /// `c` ist Partner von `a` und von `b`. Für eine Kante `x` mit `N = (x/2)²` (gerade)
    /// bzw. `N = x²` (ungerade) liefert jede Zerlegung `N = d · e` den Partner `|e − d|`
    /// bzw. `|e − d| / 2`. Zerlegt wird die Seite mit weniger Kandidaten, die andere prüft
    /// der Quadrattest. Eine Primzahl, die `k = ggT(a, b)` teilt, geht ganz an `d` oder an
    /// `e`; genau dann teilt sie `c` nicht. So entstehen nur primitive Ziegel.
    enum DirectSearch: SearchesPrimitiveBricks, PreferredSearchPath {
        static let algorithm = EulerCore.Algorithm.divisor
        static let mode = EulerCore.Mode.direct
        static let summary = String(localized: "Dritte Kante aus den Teilern eines Kantenquadrats", bundle: #bundle)
        static let preparationPhase = String(localized: "Kathetenpaare erzeugen", bundle: #bundle)

        /// Kanten je Siebblock; begrenzt den Speicher unabhängig von der Paketgröße.
        static let blockSize = 65_536

        /// Primitives Kathetenpaar mit Euklids Parametern; seine Zerlegung folgt aus `m` und `n`.
        struct Leg: Sendable {
            /// Größere Kathete.
            let big: UInt32
            /// Kleinere Kathete.
            let small: UInt32
            /// Euklid-Parameter `m > n`, teilerfremd, verschiedener Parität.
            let m: UInt32
            let n: UInt32
        }

        /// Einmal je Lauf vorbereitet und von allen Workern geteilt.
        struct Prepared: Sendable {
            /// Alle primitiven Kathetenpaare mit `big` bis zur größten gewählten Kante, nach `big` sortiert.
            let legs: [Leg]
            /// Kleinster Primfaktor bis `2m`; 0 für Primzahlen.
            let smallestFactor: [UInt32]
            /// Primzahlen bis zur Wurzel der größten gewählten Kante für die Siebblöcke.
            let primes: [Int]
        }

        static func prepareRun(_ configuration: EulerCore.Configuration) throws -> Prepared {
            let limit = configuration.selection.last?.upperBound ?? configuration.edges.upperBound
            var legs: [Leg] = []
            var m = 2
            while m * m <= 2 * limit {
                try Task.checkCancellation()
                var n = 1 + m % 2
                while n < m {
                    let odd = m * m - n * n, even = 2 * m * n
                    if max(odd, even) > limit {
                        // Für festes m fällt m² − n² und wächst 2mn.
                        if odd < even { break }
                        n += 2
                        continue
                    }
                    if gcd(m, n) == 1 {
                        legs.append(Leg(big: UInt32(max(odd, even)), small: UInt32(min(odd, even)), m: UInt32(m), n: UInt32(n)))
                    }
                    n += 2
                }
                m += 1
            }
            legs.sort { $0.big < $1.big }
            let factorLimit = 2 * m + 2
            var smallestFactor = [UInt32](repeating: 0, count: factorLimit + 1)
            var p = 2
            while p * p <= factorLimit {
                if smallestFactor[p] == 0 {
                    var j = p * p
                    while j <= factorLimit {
                        if smallestFactor[j] == 0 { smallestFactor[j] = UInt32(p) }
                        j += p
                    }
                }
                p += 1
            }
            let primes = SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(limit))))
            return Prepared(legs: legs, smallestFactor: smallestFactor, primes: primes)
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Prepared, hooks: H) throws -> RangeResult {
            var search = Scan(prepared: prepared, minimum: configuration.edges.lowerBound, hooks: hooks)
            try search.run(range)
            _ = hooks.finish(count: 0)   // Abschluss des Fortschritts; Tripel zählt der Weg nicht.
            return RangeResult(largestEdgeRange: range, bricks: search.bricks)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeWorker(configuration, addOns: addOns)
        }
    }
}

extension Divisor.DirectSearch {
    /// Aufsteigende Primfaktorliste in einem wiederverwendeten Puffer.
    struct FactorList {
        var primes = [Int](repeating: 0, count: SegmentedFactorSieve.maximumDistinctPrimes + 1)
        var exponents = [Int](repeating: 0, count: SegmentedFactorSieve.maximumDistinctPrimes + 1)
        var count = 0

        /// Exponent von `prime`, 0 wenn nicht enthalten.
        @inline(__always) func exponent(of prime: Int) -> Int {
            var i = 0
            while i < count {
                if primes[i] == prime { return exponents[i] }
                if primes[i] > prime { return 0 }
                i += 1
            }
            return 0
        }
    }

    /// Suche eines Bereichs mit wiederverwendeten Puffern; je Hook-Typ spezialisiert.
    struct Scan<H: SearchHooks> {
        let prepared: Prepared
        let minimum: Edge
        let hooks: H
        var bricks: [Brick] = []

        // Zerlegungen der aktuellen Fläche.
        private var big = FactorList(), small = FactorList(), scale = FactorList()
        private var largest = FactorList(), middle = FactorList(), scratch = FactorList()
        // Plan des Teilerwegs: Primzahl, volle Potenz in N, gemeinsam mit k.
        private var planPrime = [Int](repeating: 0, count: SegmentedFactorSieve.maximumDistinctPrimes + 1)
        private var planPower = [Int](repeating: 0, count: SegmentedFactorSieve.maximumDistinctPrimes + 1)
        private var planShared = [Bool](repeating: false, count: SegmentedFactorSieve.maximumDistinctPrimes + 1)
        private var planCount = 0
        // Werte der aktuellen Fläche für den Teilerweg.
        private var a = 0, b = 0, other = 0, limit = 0, evenSide = false, symmetric = false
        private var faceIndex = 0

        init(prepared: Prepared, minimum: Edge, hooks: H) {
            self.prepared = prepared
            self.minimum = minimum
            self.hooks = hooks
        }

        /// Durchläuft den Bereich in Siebblöcken; Fortschritt je Block, Abbruch je Fläche.
        mutating func run(_ range: ClosedRange<Edge>) throws {
            let cut = max(4, Int(integerSquareRoot(UInt64(range.upperBound))))
            var blockStart = range.lowerBound
            while blockStart <= range.upperBound {
                try hooks.step(blockStart - range.lowerBound, of: range.count)
                let blockEnd = blockStart + min(Divisor.DirectSearch.blockSize - 1, range.upperBound - blockStart)
                let sieve = SegmentedFactorSieve(range: blockStart...blockEnd, primes: prepared.primes)
                try scanBlock(blockStart, blockEnd, cut: cut, sieve: sieve)
                blockStart = blockEnd + 1
            }
        }

        /// Alle Flächen `k · (big, small)` mit `k · big` im Block.
        private mutating func scanBlock(_ low: Edge, _ high: Edge, cut: Int, sieve: SegmentedFactorSieve) throws {
            let legs = prepared.legs
            // Kleine Katheten: je Paar alle passenden k, Zerlegung einmal je Paar.
            var index = 0
            while index < legs.count && Int(legs[index].big) <= cut {
                let leg = legs[index]
                index += 1
                let first = (low + Int(leg.big) - 1) / Int(leg.big), last = high / Int(leg.big)
                guard first <= last else { continue }
                factorLeg(leg)
                for k in first...last where Self.usable(k: k, big: leg.big) {
                    try face(k: k, leg: leg, sieve: sieve)
                }
            }
            // Große Katheten: je k die Paare mit big in [low/k, high/k] per Binärsuche.
            var k = 1
            while k * cut < high {
                defer { k += 1 }
                let lower = max(cut + 1, (low + k - 1) / k), upper = high / k
                guard lower <= upper else { continue }
                var start = 0, end = legs.count
                while start < end {
                    let mid = (start + end) / 2
                    if Int(legs[mid].big) < lower { start = mid + 1 } else { end = mid }
                }
                while start < legs.count && Int(legs[start].big) <= upper {
                    let leg = legs[start]
                    start += 1
                    guard Self.usable(k: k, big: leg.big) else { continue }
                    factorLeg(leg)
                    try face(k: k, leg: leg, sieve: sieve)
                }
            }
        }

        /// Ob die Fläche `k · (big, small)` die Fläche mit größter Kante eines primitiven Ziegels sein kann.
        @inline(__always) static func usable(k: Int, big: UInt32) -> Bool {
            k & 3 == 0 || (k & 1 == 1 && big & 1 == 1)
        }

        /// Zerlegt beide Katheten aus `m − n`, `m + n`, `m` und `n`.
        private mutating func factorLeg(_ leg: Leg) {
            let m = Int(leg.m), n = Int(leg.n)
            // m² − n² = (m − n)(m + n) mit teilerfremden, ungeraden Faktoren; 2mn mit teilerfremden m, n.
            // largest und middle dienen hier nur als Zwischenspeicher.
            let oddIsBig = (m - n) * (m + n) == Int(leg.big)
            let table = prepared.smallestFactor
            Self.factor(m - n, table: table, into: &scratch)
            Self.factor(m + n, table: table, into: &largest)
            Self.merge(scratch, largest, into: &middle)
            if oddIsBig { swap(&big, &middle) } else { swap(&small, &middle) }
            Self.factor(m, table: table, into: &scratch)
            Self.factor(n, table: table, into: &largest)
            Self.merge(scratch, largest, into: &middle)
            Self.addTwo(to: &middle)
            if oddIsBig { swap(&small, &middle) } else { swap(&big, &middle) }
        }

        // Die Hilfen sind statisch: Als Methoden mit inout auf eine Eigenschaft von self
        // müsste Swift self für jeden Aufruf kopieren.

        /// Zerlegt einen kleinen Wert über die Tabelle kleinster Primfaktoren.
        private static func factor(_ value: Int, table: [UInt32], into list: inout FactorList) {
            list.count = 0
            var rest = value
            while rest > 1 {
                let stored = Int(table[rest])
                let p = stored == 0 ? rest : stored
                var exponent = 0
                repeat {
                    rest /= p
                    exponent += 1
                } while rest % p == 0
                list.primes[list.count] = p
                list.exponents[list.count] = exponent
                list.count += 1
            }
        }

        /// Vereinigt zwei aufsteigende Listen; gleiche Primzahlen addieren ihre Exponenten.
        private static func merge(_ x: FactorList, _ y: FactorList, into result: inout FactorList) {
            result.count = 0
            var i = 0, j = 0
            while true {
                let px = i < x.count ? x.primes[i] : Int.max
                let py = j < y.count ? y.primes[j] : Int.max
                let p = min(px, py)
                if p == Int.max { break }
                var exponent = 0
                if px == p { exponent += x.exponents[i]; i += 1 }
                if py == p { exponent += y.exponents[j]; j += 1 }
                result.primes[result.count] = p
                result.exponents[result.count] = exponent
                result.count += 1
            }
        }

        /// Multipliziert eine aufsteigende Liste mit 2.
        private static func addTwo(to list: inout FactorList) {
            if list.count > 0 && list.primes[0] == 2 {
                list.exponents[0] += 1
                return
            }
            var i = list.count
            while i > 0 {
                list.primes[i] = list.primes[i - 1]
                list.exponents[i] = list.exponents[i - 1]
                i -= 1
            }
            list.primes[0] = 2
            list.exponents[0] = 1
            list.count += 1
        }

        /// Prüft eine Fläche; `big` und `small` sind bereits zerlegt.
        private mutating func face(k: Int, leg: Leg, sieve: SegmentedFactorSieve) throws {
            try hooks.checkpoint(faceIndex)
            faceIndex &+= 1
            a = k * Int(leg.big)
            b = k * Int(leg.small)
            guard b >= minimum else { return }
            let aEven = k & 3 == 0
            // Zerlegung von a aus dem Sieb, k = a / big durch Abziehen der Exponenten.
            largest.count = 0
            scale.count = 0
            for power in sieve.factors(of: a) {
                largest.primes[largest.count] = power.prime
                largest.exponents[largest.count] = power.exponent
                largest.count += 1
                let rest = power.exponent - big.exponent(of: power.prime)
                if rest > 0 {
                    scale.primes[scale.count] = power.prime
                    scale.exponents[scale.count] = rest
                    scale.count += 1
                }
            }
            Self.merge(scale, small, into: &middle)
            let costA = cost(of: largest, even: a & 1 == 0)
            let costB = cost(of: middle, even: b & 1 == 0)
            let useA = costA < costB
            let x = useA ? a : b
            evenSide = x & 1 == 0
            other = useA ? b : a
            buildPlan(fromLargest: useA, even: evenSide)
            let n = evenSide ? (x / 2) * (x / 2) : x * x
            let bound = aEven ? a : b                  // c < a bzw. c < b
            limit = evenSide ? bound : 2 * bound
            // Eine gemeinsame Primzahl liegt fest in e; so entsteht jedes c genau einmal.
            var free = n
            symmetric = false
            for i in 0..<planCount where planShared[i] {
                free /= planPower[i]
                symmetric = true
                var j = i
                while j + 1 < planCount {
                    planPrime[j] = planPrime[j + 1]
                    planPower[j] = planPower[j + 1]
                    planShared[j] = planShared[j + 1]
                    j += 1
                }
                planCount -= 1
                break
            }
            walk(planCount, 1, n, free)
        }

        /// Anzahl der Kandidaten vor den Schranken.
        @inline(__always) private func cost(of list: FactorList, even: Bool) -> Int {
            var result = 1
            for i in 0..<list.count {
                var e = list.exponents[i]
                if list.primes[i] == 2 { if even { e -= 1 } }
                guard e > 0 else { continue }
                result *= scale.exponent(of: list.primes[i]) > 0 ? 2 : 2 * e + 1
            }
            return result
        }

        /// Legt Primzahlen und volle Potenzen von `N` ab; gemeinsam heißt: teilt `k`.
        private mutating func buildPlan(fromLargest: Bool, even: Bool) {
            planCount = 0
            let count = fromLargest ? largest.count : middle.count
            for i in 0..<count {
                let p = fromLargest ? largest.primes[i] : middle.primes[i]
                var e = fromLargest ? largest.exponents[i] : middle.exponents[i]
                if p == 2 { if even { e -= 1 } }        // x/2
                guard e > 0 else { continue }
                var power = 1
                for _ in 0..<(2 * e) { power &*= p }    // power teilt N ≤ Int.max
                planPrime[planCount] = p
                planPower[planCount] = power
                planShared[planCount] = scale.exponent(of: p) > 0
                planCount += 1
            }
        }

        /// Verteilt die Potenzen auf `d · e = N`; noch nicht verteilte stecken in `e` (Produkt `free`).
        ///
        /// Mit `symmetric` liegt eine gemeinsame Primzahl fest in `e`, und `c = |e − d|`;
        /// sonst gilt `d < e`. Zweige, deren kleinster möglicher Abstand die Schranke
        /// erreicht, entfallen.
        private mutating func walk(_ index: Int, _ d: Int, _ e: Int, _ free: Int) {
            if symmetric {
                if d - e >= limit || e / free - d * free >= limit { return }
            } else if d >= e || e / free - d * free >= limit {
                return
            }
            if index == 0 {
                if d == e { return }
                let gap = d < e ? e - d : d - e
                let c = evenSide ? gap : gap / 2
                guard c >= minimum, Side(other).perfectFaceDiagonal(with: Side(c)) != nil else { return }
                let brick = Brick(uncheckedA: a, b: b, c: c)
                assert(brick.isPrimitive)
                bricks.append(brick)
                return
            }
            let p = planPrime[index - 1], power = planPower[index - 1]
            let rest = free / power
            walk(index - 1, d, e, rest)
            if planShared[index - 1] {
                walk(index - 1, d * power, e / power, rest)
            } else {
                var t = power
                while t > 1 {
                    walk(index - 1, d * t, e / t, rest)
                    t /= p
                }
            }
        }
    }
}
