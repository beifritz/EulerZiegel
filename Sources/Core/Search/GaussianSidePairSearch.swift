/// Seitenpaarsuche über Gaußsche Zahlen, je größter Kante ohne Vorbereitung.
///
/// Zu jeder Kante `a` werden alle Partner `b < a` mit `a² + b² = □` aus der
/// Primfaktorzerlegung von `a` bestimmt. Jedes Paar ist eindeutig `k · w²` mit
/// Skalierung `k = gcd(a, b)` und primitivem Erzeuger `w = m + n·i`. Die primitive
/// Kathete `a' = a / k` ist entweder `Re(w²) = (m − n)(m + n)` (ungerade) oder
/// `Im(w²) = 2mn` (durch 4 teilbar). Weil `m` und `n` teilerfremd sind, geht jede
/// Primzahlpotenz ganz an einen Faktor (unitäre Zerlegung); so entstehen genau
/// `2^(ω(a') − 1)` Erzeuger ohne Probieren.
enum GaussianSidePairSearch: CountsTriplets, UsesSidePairTable {
    static let algorithm = BrickSearchAlgorithm.gaussian
    static let mode = BrickSearchMode.sidePairs
    static let summary = "Partner je Kante aus Gaußschen Zahlen mit gemeinsamer Ziegelsuche"
    static var optionAxes: [BrickSearchOptionAxis] { GaussianOptions.axes }

    /// Partner einer Kante mit Herkunft aus Gaußschen Zahlen.
    struct Partner: Hashable, Sendable {
        /// Kleinere Kathete `b`.
        let low: Side
        /// Skalierung `k = gcd(a, b)`.
        let scale: Int
        /// Primitiver Erzeuger `w = m + n·i`.
        let generator: GaussInt
    }

    /// Kanten je Siebblock; begrenzt den Speicher unabhängig von der Bereichsgröße.
    static let blockSize = 65_536

    /// Bestimmt alle kleineren Partner einer Kante per Probedivision (Referenz).
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - minimum: Kleinster erlaubter Partner.
    /// - Returns: Partner `minimum ≤ b < a` ohne festgelegte Reihenfolge, jeder genau einmal.
    static func partners(of a: Edge, minimum: Edge) -> [Partner] {
        partners(of: a, factors: SegmentedFactorSieve.trialFactors(of: a), minimum: minimum)
    }

    /// Bestimmt alle kleineren Partner einer Kante aus ihrer Primfaktorzerlegung.
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - factors: Vollständige Primfaktorzerlegung von `a`.
    ///   - minimum: Kleinster erlaubter Partner.
    /// - Returns: Partner `minimum ≤ b < a` ohne festgelegte Reihenfolge, jeder genau einmal.
    static func partners(of a: Edge, factors: some Collection<PrimePower>, minimum: Edge) -> [Partner] {
        var workspace = PartnerWorkspace()
        var result: [Partner] = []
        forEachPartner(of: a, factors: factors, minimum: minimum, workspace: &workspace) { result.append($0) }
        return result
    }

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
    /// - Parameters:
    ///   - a: Positive größte Kante.
    ///   - factors: Vollständige, aufsteigende Primfaktorzerlegung von `a`.
    ///   - minimum: Kleinster erlaubter Partner.
    ///   - workspace: Wiederverwendbare Puffer.
    ///   - body: Erhält jeden Partner `minimum ≤ b < a` genau einmal.
    static func forEachPartner(of a: Edge, factors: some Collection<PrimePower>, minimum: Edge, workspace: inout PartnerWorkspace, _ body: (Partner) -> Void) {
        forEachPartner(of: a, factors: factors, minimum: minimum, workspace: &workspace, masks: HalfMasks.self, body)
    }

    /// Wie oben, mit der Maskenregel als Typ `M`.
    @inline(__always)
    static func forEachPartner<M: GaussianMaskRule>(of a: Edge, factors: some Collection<PrimePower>, minimum: Edge, workspace: inout PartnerWorkspace, masks: M.Type, _ body: (Partner) -> Void) {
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
            if usable && parts > 0 {
                emitGenerators(a: a, scale: scale, parts: parts, legIsReal: legIsReal, minimum: minimum, values: workspace.values, masks: M.self, body)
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
    private static func emitGenerators<M: GaussianMaskRule>(a: Edge, scale: Int, parts: Int, legIsReal: Bool, minimum: Edge, values: [Int], masks: M.Type, _ body: (Partner) -> Void) {
        var product = 1
        for index in 0..<parts { product *= values[index] }
        // HalfMasks: Das höchste Bit bleibt frei; von jeder Maske und ihrer
        // Komplementmaske wird genau eine besucht. AllMasks: alle Masken, die
        // Hälfte mit smaller > larger wird verworfen.
        let variableParts = M.halvesMasks ? parts - 1 : parts
        for mask in 0..<(1 << variableParts) {
            var selected = 1
            for index in 0..<variableParts where mask & (1 << index) != 0 { selected *= values[index] }
            let complement = product / selected
            let smaller: Int
            let larger: Int
            if M.halvesMasks {
                guard selected != complement else { continue }
                smaller = min(selected, complement)
                larger = max(selected, complement)
            } else {
                guard selected < complement else { continue }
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
            guard low >= minimum && low < a else { continue }
            body(Partner(low: Side(low), scale: scale, generator: generator))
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
            try searchSidePairs(configuration: configuration, largestEdges: largestEdges, hooks: hooks, strategy: strategy)
        }
    }

    /// Seitenpaarsuche mit der Strategie als Typ `S`.
    private static func searchSidePairs<H: SearchHooks, S: GaussianStrategy>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H, strategy: S.Type) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
        var bricks: [Brick] = []
        let minimum = configuration.edges.lowerBound
        let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
        var workspace = PartnerWorkspace()
        var blockStart = largestEdges.lowerBound
        while blockStart <= largestEdges.upperBound {
            let blockEnd = blockStart + min(blockSize - 1, largestEdges.upperBound - blockStart)
            let source = S.Factors(block: blockStart...blockEnd, primes: primes)
            for a in blockStart...blockEnd {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self) { partner in
                    SidePairCollector.addPair(LegPair(high: a, low: partner.low.value), firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks, hooks: hooks)
                }
            }
            blockStart = blockEnd + 1
        }
        return (try hooks.finish(pairs: pairs), bricks)
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    ///
    /// Die Hook-Variante wird einmal je Lauf gewählt, damit jede Variante
    /// getrennt spezialisiert wird.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion ohne globale Vorberechnung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        guard addOns.enabled else {
            return { range in
                let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: NoHooks())
                return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
            }
        }
        return { range in
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, hooks: RuntimeHooks(addOns, range: range))
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}
