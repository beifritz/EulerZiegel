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
            // Alle Puffer liegen in einer Allokation auf dem Stack; Zeiger sparen die
            // Bereichs- und Eindeutigkeitsprüfungen der Arrays im Teilerweg.
            let bricks = try withUnsafeTemporaryAllocation(of: Int.self, capacity: Scan<H>.storageSize) { storage in
                try prepared.legs.withUnsafeBufferPointer { legs in
                    try prepared.smallestFactor.withUnsafeBufferPointer { table in
                        var search = Scan(legs: legs, table: table, primes: prepared.primes, storage: storage,
                                          minimum: configuration.edges.lowerBound, hooks: hooks)
                        try search.run(range)
                        return search.bricks
                    }
                }
            }
            _ = hooks.finish(count: 0)   // Abschluss des Fortschritts; Tripel zählt der Weg nicht.
            return RangeResult(largestEdgeRange: range, bricks: bricks)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeWorker(configuration, addOns: addOns)
        }
    }
}

extension Divisor.DirectSearch {
    /// Plätze je Liste: höchstens neun verschiedene Primfaktoren je Kante, dazu die 2 aus `addTwo`.
    static let slots = SegmentedFactorSieve.maximumDistinctPrimes + 1

    /// Aufsteigende Primfaktorliste in einem Ausschnitt des Puffers von `Scan`.
    struct FactorList {
        let primes: UnsafeMutablePointer<Int>
        let exponents: UnsafeMutablePointer<Int>
        /// 1, wenn die Primzahl die Skalierung `k` teilt; nur bei `largest` und `middle` gesetzt.
        let shared: UnsafeMutablePointer<Int>
        var count = 0

        /// Belegt `3 · slots` Plätze ab `base`.
        init(_ base: UnsafeMutablePointer<Int>) {
            primes = base
            exponents = base + Divisor.DirectSearch.slots
            shared = base + 2 * Divisor.DirectSearch.slots
        }
    }

    /// Suche eines Bereichs mit wiederverwendeten Puffern; je Hook-Typ spezialisiert.
    struct Scan<H: SearchHooks> {
        /// Plätze im Puffer: sechs Faktorlisten zu je drei und vier Planspalten zu je einem Ausschnitt.
        static var storageSize: Int { 22 * Divisor.DirectSearch.slots + 1 }

        let legs: UnsafeBufferPointer<Leg>
        let table: UnsafeBufferPointer<UInt32>
        let primes: [Int]
        let minimum: Edge
        let hooks: H
        var bricks: [Brick] = []

        // Zerlegungen der aktuellen Fläche.
        private var big, small, scale, largest, middle, scratch: FactorList
        // Plan des Teilerwegs: Primzahl, volle Potenz in N, gemeinsam mit k (0 oder 1),
        // Produkt der Potenzen unterhalb jeder Stufe (planCount + 1 Einträge).
        private let planPrime, planPower, planShared, planRest: UnsafeMutablePointer<Int>
        private var planCount = 0
        // Werte der aktuellen Fläche für den Teilerweg.
        private var a = 0, b = 0, other = 0, limit = 0, square = 0, evenSide = false, symmetric = false
        private var faceIndex = 0

        /// `storage` muss `storageSize` Plätze haben und so lange leben wie die Suche.
        init(legs: UnsafeBufferPointer<Leg>, table: UnsafeBufferPointer<UInt32>, primes: [Int],
             storage: UnsafeMutableBufferPointer<Int>, minimum: Edge, hooks: H) {
            precondition(storage.count >= Self.storageSize)
            let base = storage.baseAddress!, slots = Divisor.DirectSearch.slots
            self.legs = legs
            self.table = table
            self.primes = primes
            self.minimum = minimum
            self.hooks = hooks
            big = FactorList(base)
            small = FactorList(base + 3 * slots)
            scale = FactorList(base + 6 * slots)
            largest = FactorList(base + 9 * slots)
            middle = FactorList(base + 12 * slots)
            scratch = FactorList(base + 15 * slots)
            planPrime = base + 18 * slots
            planPower = base + 19 * slots
            planShared = base + 20 * slots
            planRest = base + 21 * slots
        }

        /// Durchläuft den Bereich in Siebblöcken; Fortschritt je Block, Abbruch je Fläche.
        mutating func run(_ range: ClosedRange<Edge>) throws {
            // Paare bis zur Blockgröße haben oft mehrere Vielfache je Block; die erste Schleife
            // zerlegt sie einmal je Block statt je Fläche.
            let cut = max(Divisor.DirectSearch.blockSize, Int(integerSquareRoot(UInt64(range.upperBound))))
            var blockStart = range.lowerBound
            while blockStart <= range.upperBound {
                try hooks.step(blockStart - range.lowerBound, of: range.count)
                let blockEnd = blockStart + min(Divisor.DirectSearch.blockSize - 1, range.upperBound - blockStart)
                let sieve = SegmentedFactorSieve(range: blockStart...blockEnd, primes: primes)
                try scanBlock(blockStart, blockEnd, cut: cut, sieve: sieve)
                blockStart = blockEnd + 1
            }
        }

        /// Alle Flächen `k · (big, small)` mit `k · big` im Block.
        private mutating func scanBlock(_ low: Edge, _ high: Edge, cut: Int, sieve: SegmentedFactorSieve) throws {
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
        // müsste Swift self für jeden Aufruf kopieren. Sie schreiben nur durch die Zeiger;
        // inout gilt allein dem Zähler.

        /// Zerlegt einen kleinen Wert über die Tabelle kleinster Primfaktoren.
        private static func factor(_ value: Int, table: UnsafeBufferPointer<UInt32>, into list: inout FactorList) {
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
        /// Mit `marking` sind die Primzahlen aus `x` als gemeinsam mit `k` markiert.
        private static func merge(_ x: FactorList, _ y: FactorList, into result: inout FactorList, marking: Bool = false) {
            result.count = 0
            var i = 0, j = 0
            while true {
                let px = i < x.count ? x.primes[i] : Int.max
                let py = j < y.count ? y.primes[j] : Int.max
                let p = min(px, py)
                if p == Int.max { break }
                var exponent = 0, shared = 0
                if px == p { exponent += x.exponents[i]; i += 1; shared = 1 }
                if py == p { exponent += y.exponents[j]; j += 1 }
                result.primes[result.count] = p
                result.exponents[result.count] = exponent
                if marking { result.shared[result.count] = shared }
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
            // Zerlegung von a aus dem Sieb, k = a / big durch Abziehen der Exponenten;
            // beide Listen sind aufsteigend, j läuft in big mit.
            largest.count = 0
            scale.count = 0
            var j = 0
            for power in sieve.factors(of: a) {
                let p = power.prime
                while j < big.count && big.primes[j] < p { j += 1 }
                let rest = j < big.count && big.primes[j] == p ? power.exponent - big.exponents[j] : power.exponent
                largest.primes[largest.count] = p
                largest.exponents[largest.count] = power.exponent
                largest.shared[largest.count] = rest > 0 ? 1 : 0
                largest.count += 1
                if rest > 0 {
                    scale.primes[scale.count] = p
                    scale.exponents[scale.count] = rest
                    scale.count += 1
                }
            }
            Self.merge(scale, small, into: &middle, marking: true)
            let costA = cost(of: largest, even: a & 1 == 0)
            let costB = cost(of: middle, even: b & 1 == 0)
            let useA = costA < costB
            let x = useA ? a : b
            evenSide = x & 1 == 0
            other = useA ? b : a
            buildPlan(fromLargest: useA, even: evenSide)
            square = evenSide ? (x / 2) * (x / 2) : x * x
            let bound = aEven ? a : b                  // c < a bzw. c < b
            limit = evenSide ? bound : 2 * bound
            // Eine gemeinsame Primzahl liegt fest in e; so entsteht jedes c genau einmal.
            symmetric = false
            for i in 0..<planCount where planShared[i] != 0 {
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
            planRest[0] = 1
            for i in 0..<planCount { planRest[i + 1] = planRest[i] * planPower[i] }
            _ = visit(planCount, 1)
        }

        /// Anzahl der Kandidaten vor den Schranken.
        @inline(__always) private func cost(of list: FactorList, even: Bool) -> Int {
            var result = 1
            for i in 0..<list.count {
                var e = list.exponents[i]
                if list.primes[i] == 2 { if even { e -= 1 } }
                guard e > 0 else { continue }
                result *= list.shared[i] != 0 ? 2 : 2 * e + 1
            }
            return result
        }

        /// Legt Primzahlen und volle Potenzen von `N` ab; gemeinsam heißt: teilt `k`.
        private mutating func buildPlan(fromLargest: Bool, even: Bool) {
            planCount = 0
            let list = fromLargest ? largest : middle
            for i in 0..<list.count {
                let p = list.primes[i]
                var e = list.exponents[i]
                if p == 2 { if even { e -= 1 } }        // x/2
                guard e > 0 else { continue }
                var power = 1
                for _ in 0..<(2 * e) { power &*= p }    // power teilt N ≤ Int.max
                planPrime[planCount] = p
                planPower[planCount] = power
                planShared[planCount] = list.shared[i]
                planCount += 1
            }
        }

        /// Lage eines Knotens `(index, d)` des Teilerwegs zu den Schranken.
        enum Bound {
            /// Selbst bei allen freien Potenzen in `d` bleibt der Abstand zu groß; größeres `d` versuchen.
            case below
            /// Der Knoten kann zu einem Kandidaten führen.
            case inside
            /// `d` ist zu groß; jedes größere `d` ebenso.
            case above
        }

        /// Ordnet einen Knoten ein; `e = N / d`, weil `d` stets `N` (`square`) teilt.
        ///
        /// Noch nicht verteilte Potenzen stecken in `e`, ihr Produkt ist `planRest[index]`.
        /// Mit `symmetric` liegt eine gemeinsame Primzahl fest in `e`, und `c = |e − d|`;
        /// sonst gilt `d < e`. Alle Schranken sind Produkte statt Quotienten: Weil die
        /// Faktoren `N` teilen, gilt etwa `d ≥ N / d` genau dann, wenn `d² ≥ N`. Ein Überlauf
        /// heißt, dass das Produkt größer als `N` ist.
        @inline(__always) private func bound(_ index: Int, _ d: Int) -> Bound {
            if symmetric {
                // d − e ≥ limit  ⇔  (d − limit) · d ≥ N
                if d > limit {
                    let (product, overflow) = (d - limit).multipliedReportingOverflow(by: d)
                    if overflow || product >= square { return .above }
                }
            } else {
                let (product, overflow) = d.multipliedReportingOverflow(by: d)
                if overflow || product >= square { return .above }   // d ≥ e
            }
            // Kleinster Abstand, wenn alle freien Potenzen an d gehen: N / y − y mit y = d · free.
            let y = d &* planRest[index]
            let (reach, overflow) = y.multipliedReportingOverflow(by: y + limit)
            return !overflow && reach <= square ? .below : .inside
        }

        /// Prüft einen Knoten und steigt bei Bedarf ab; Blätter prüft sie ohne weiteren Aufruf.
        @inline(__always) private mutating func visit(_ index: Int, _ d: Int) -> Bound {
            let position = bound(index, d)
            if position == .inside {
                if index == 0 { leaf(d) } else { walk(index, d) }
            }
            return position
        }

        /// Verteilt die Potenz der Stufe `index − 1` auf `d` und `e`; der Knoten liegt innerhalb der Schranken.
        ///
        /// `d` wächst mit jeder Teilpotenz. Liegt ein Kind über der Schranke, gilt das für alle weiteren.
        private mutating func walk(_ index: Int, _ d: Int) {
            let child = index - 1
            let p = planPrime[child], power = planPower[child]
            if visit(child, d) == .above { return }
            if planShared[child] != 0 {
                _ = visit(child, d &* power)
                return
            }
            var t = p
            while visit(child, d &* t) != .above && t != power {
                t &*= p
            }
        }

        /// Prüft den Kandidaten `c` zu `d · e = N`.
        @inline(__always) private mutating func leaf(_ d: Int) {
            let e = square / d
            if d == e { return }
            let gap = d < e ? e - d : d - e
            let c = evenSide ? gap : gap / 2
            guard c >= minimum, Side(other).perfectFaceDiagonal(with: Side(c)) != nil else { return }
            let brick = Brick(uncheckedA: a, b: b, c: c)
            assert(brick.isPrimitive)
            bricks.append(brick)
        }
    }
}
