/// Seitenpaarsuche über Gaußsche Zahlen, je größter Kante ohne Vorbereitung.
///
/// Zu jeder Kante `a` werden alle Partner `b < a` mit `a² + b² = □` aus der
/// Primfaktorzerlegung von `a` bestimmt. Jedes Paar ist eindeutig `k · w²` mit
/// Skalierung `k = gcd(a, b)` und primitivem Erzeuger `w = m + n·i`. Die primitive
/// Kathete `a' = a / k` ist entweder `Re(w²) = (m − n)(m + n)` (ungerade) oder
/// `Im(w²) = 2mn` (durch 4 teilbar). Weil `m` und `n` teilerfremd sind, geht jede
/// Primzahlpotenz ganz an einen Faktor (unitäre Zerlegung); so entstehen genau
/// `2^(ω(a') − 1)` Erzeuger ohne Probieren.
enum GaussianSidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps {
    static let algorithm = BrickSearchAlgorithm.gaussian
    static let mode = BrickSearchMode.sidePairs
    static let summary = "Partner je Kante aus Gaußschen Zahlen mit gemeinsamer Ziegelsuche"
    static let searchPhase = "Zerlegen und Suchen"
    static var optionAxes: [BrickSearchOptionAxis] { GaussianOptions.axes + [BrickSelection.axis] }

    /// Kanten je Siebblock; begrenzt den Speicher unabhängig von der Bereichsgröße.
    static let blockSize = 65_536

    /// Wiederverwendbare Puffer, damit die Partnererzeugung keinen Speicher anfordert.
    struct PartnerWorkspace {
        fileprivate var primes: [Int]
        fileprivate var exponents: [Int]
        fileprivate var used: [Int]
        fileprivate var values: [Int]

        /// Legt Puffer für die größtmögliche Zahl verschiedener Primfaktoren an.
        init() {
            let size = SegmentedFactorSieve.maximumDistinctPrimes
            primes = Array(repeating: 0, count: size)
            exponents = Array(repeating: 0, count: size)
            used = Array(repeating: 0, count: size)
            values = Array(repeating: 0, count: size)
        }
    }

    /// Übergibt alle kleineren Partner einer Kante, ohne Speicher anzufordern.
    ///
    /// Jeder Partner entsteht aus genau einem Erzeuger `k · w²`; Debug-Builds prüfen
    /// per `assert`, dass `w` primitiv ist und das Paar rekonstruiert.
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - factors: Vollständige, aufsteigende Primfaktorzerlegung von `a`.
    ///   - minimum: Kleinster erlaubter Partner.
    ///   - workspace: Wiederverwendbare Puffer.
    ///   - masks: Maskenregel als Typ `M` (`HalfMasks` oder `AllMasks`).
    ///   - hooks: Zählen Skalierungen, Masken und Partner (Filterstatistik); sonst wirkungslos.
    ///   - body: Erhält jeden Partner `minimum ≤ b < a` genau einmal.
    @inline(__always)
    static func forEachPartner<M: GaussianMaskRule, H: SearchHooks>(of a: Edge, factors: some Collection<PrimePower>, minimum: Edge, workspace: inout PartnerWorkspace, masks: M.Type, hooks: H, _ body: (Side) -> Void) {
        var count = 0
        for power in factors {
            workspace.primes[count] = power.prime
            workspace.exponents[count] = power.exponent
            workspace.used[count] = 0
            count += 1
        }
        // Zähler über alle Exponentenvektoren f ≤ e; k = Π p^f durchläuft alle Teiler von a.
        while true {
            var scale = 1
            var parts = 0
            var legIsReal = true
            var usable = true
            for index in 0..<count {
                let prime = workspace.primes[index]
                let used = workspace.used[index]
                for _ in 0..<used { scale *= prime }
                var remaining = workspace.exponents[index] - used
                guard remaining > 0 else { continue }
                if prime == 2 {
                    // Gerade: a' = 2mn erfordert 4 | a'; zerlegt wird mn = a' / 2.
                    guard remaining >= 2 else { usable = false; break }
                    remaining -= 1
                    legIsReal = false
                }
                var value = 1
                for _ in 0..<remaining { value *= prime }
                workspace.values[parts] = value
                parts += 1
            }
            // Ungerade: a' = (m − n)(m + n) erfordert a' > 1.
            hooks.countFilter(.scale)
            if usable && parts > 0 {
                emitGenerators(a: a, scale: scale, parts: parts, legIsReal: legIsReal, minimum: minimum, values: workspace.values, masks: M.self, hooks: hooks, body)
            } else {
                hooks.countFilter(.unusableScale)
            }

            var index = 0
            while index < count && workspace.used[index] == workspace.exponents[index] {
                workspace.used[index] = 0
                index += 1
            }
            guard index < count else { break }
            workspace.used[index] += 1
        }
    }

    /// Erzeugt alle primitiven Erzeuger aus den unitären Teilen der primitiven Kathete.
    private static func emitGenerators<M: GaussianMaskRule, H: SearchHooks>(a: Edge, scale: Int, parts: Int, legIsReal: Bool, minimum: Edge, values: [Int], masks: M.Type, hooks: H, _ body: (Side) -> Void) {
        var product = 1
        for index in 0..<parts { product *= values[index] }
        // HalfMasks: Das höchste Bit bleibt frei; von jeder Maske und ihrer
        // Komplementmaske wird genau eine besucht. AllMasks: alle Masken, die
        // Hälfte mit smaller > larger wird verworfen.
        let variableParts = M.halvesMasks ? parts - 1 : parts
        hooks.countFilter(.mask, times: 1 << variableParts)
        for mask in 0..<(1 << variableParts) {
            var selected = 1
            for index in 0..<variableParts where mask & (1 << index) != 0 { selected *= values[index] }
            let complement = product / selected
            let smaller: Int
            let larger: Int
            if M.halvesMasks {
                guard selected != complement else { hooks.countFilter(.rejectedMask); continue }
                smaller = min(selected, complement)
                larger = max(selected, complement)
            } else {
                guard selected < complement else { hooks.countFilter(.rejectedMask); continue }
                smaller = selected
                larger = complement
            }
            let generator = legIsReal
                ? GaussInt(re: (larger + smaller) / 2, im: (larger - smaller) / 2)
                : GaussInt(re: larger, im: smaller)
            assert(generator.isPrimitiveGenerator)
            let square = generator.squared()
            assert(scale * (legIsReal ? square.re : square.im) == a)
            let low = scale * (legIsReal ? square.im : square.re)
            guard low < a else { hooks.countFilter(.largerPartner); continue }
            guard low >= minimum else { hooks.countFilter(.rejectedPartner); continue }
            hooks.countFilter(.partner)
            body(Side(low))
        }
    }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func searchSidePairs<H: SearchHooks>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        // Strategie einmal je Bereich wählen; die Schleifen werden je Typ spezialisiert.
        try configuration.withGaussianStrategy(SidePairsWork(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
    }

    /// Seitenpaarsuche eines Bereichs, je Gauß-Strategie spezialisiert.
    private struct SidePairsWork<H: SearchHooks>: GaussianStrategyWork {
        let configuration: BrickSearchConfiguration
        let largestEdges: ClosedRange<Edge>
        let hooks: H

        func run<S: GaussianStrategy>(_ strategy: S.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            switch configuration.option(BrickSelection.axis) {
            case "all":
                try SidePairTable.scan(largestEdges, source: GaussianPartners<S>(minimum: configuration.edges.lowerBound, largestEdges: largestEdges), hooks: hooks)
            case "primitive":
                try primitiveScan(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, hooks: hooks, strategy: S.self)
            case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem bricks=\(value)")
            }
        }
    }

    /// Primitive Suche (`bricks=primitive`): Kanten `a ≡ 2 (mod 4)` und Partner `≡ 2 (mod 4)`
    /// entfallen; die Tabelle prüft nur Paare mit genau einer ungeraden Kante.
    /// - Parameters:
    ///   - minimum: Kleinste erlaubte Kathete.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - hooks: Add-ons; die Tripelzahl zählt die eingetragenen Paare.
    ///   - strategy: Gauß-Strategie.
    /// - Returns: Anzahl eingetragener Paare, sofern gezählt, und primitive Ziegel.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    private static func primitiveScan<H: SearchHooks, S: GaussianStrategy>(minimum: Edge, largestEdges: ClosedRange<Edge>, hooks: H,
                                                                           strategy: S.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var table = PrimitiveSidePairTable(range: largestEdges)
        let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
        var workspace = PartnerWorkspace()
        var blockStart = largestEdges.lowerBound
        while blockStart <= largestEdges.upperBound {
            let blockEnd = blockStart + min(blockSize - 1, largestEdges.upperBound - blockStart)
            let source = S.Factors(block: blockStart...blockEnd, primes: primes)
            for a in blockStart...blockEnd {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                if a & 3 == 2 { continue }
                forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
                    if partner.value & 3 != 2 { table.add(LegPair(high: a, low: partner.value)) }
                }
            }
            blockStart = blockEnd + 1
        }
        hooks.countFilter(.pairCheck, times: table.pairCheckCount)
        hooks.countFilter(.pairHit, times: table.bricks.count)
        return (hooks.finish(count: table.count), table.bricks)
    }

    /// Paarquelle: Partner je größter Kante aus der Primfaktorzerlegung; Strategie als Typ `S`.
    struct GaussianPartners<S: GaussianStrategy>: SidePairSource {
        /// Kleinste erlaubte Kathete.
        let minimum: Edge
        /// Bereich der größten Kante.
        let largestEdges: ClosedRange<Edge>

        @inline(__always)
        func collect<H: SearchHooks>(into table: inout SidePairTable, hooks: H) throws {
            let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
            var workspace = PartnerWorkspace()
            var blockStart = largestEdges.lowerBound
            while blockStart <= largestEdges.upperBound {
                let blockEnd = blockStart + min(blockSize - 1, largestEdges.upperBound - blockStart)
                let source = S.Factors(block: blockStart...blockEnd, primes: primes)
                for a in blockStart...blockEnd {
                    try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                    forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
                        table.add(LegPair(high: a, low: partner.value), hooks: hooks)
                    }
                }
                blockStart = blockEnd + 1
            }
            // Paarprüfungen nachträglich: Jeder neue Partner einer Kante wird gegen alle
            // früheren geprüft (`SidePairTable.add`), also n(n − 1)/2 je Zeile.
            hooks.countFilter(.pairCheck, times: table.rows.reduce(0) { $0 + $1.count * ($1.count - 1) / 2 })
            hooks.countFilter(.pairHit, times: table.bricks.count)
        }
    }

    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: BrickSearchConfiguration, prepared: Void, hooks: H) throws -> RangeResult {
        let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: hooks)
        return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
    }

    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try makeFilterCountingWorker(configuration, addOns: addOns)
    }
}
