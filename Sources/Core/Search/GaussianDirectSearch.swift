/// Direkte Gauß-Suche ohne Seitenpaartabelle.
///
/// Zu jeder größten Kante `a` liefert `GaussianSidePairSearch.forEachPartner` alle
/// Partner `b < a` mit `a² + b² = □` auf einmal. Deshalb genügt es, diese Partner
/// in einem wiederverwendeten Puffer zu sammeln und paarweise auf eine ganzzahlige
/// dritte Flächendiagonale zu prüfen. Die Tabelle mit einer Zeile je Kante, die die
/// SidePairs-Suchwege für verstreut eintreffende Paare brauchen, entfällt; der
/// Speicher je Bereich bleibt auf die Partner einer Kante begrenzt.
enum GaussianDirectSearch: CountsTriplets {
    static let algorithm = BrickSearchAlgorithm.gaussian
    static let mode = BrickSearchMode.direct
    static let summary = "Partner je Kante paarweise prüfen, ohne Seitenpaartabelle"
    static var optionAxes: [BrickSearchOptionAxis] { GaussianOptions.axes }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
    /// - Returns: Bereichsergebnis mit Ziegeln ohne festgelegte Reihenfolge und
    ///   Tripelzahl, sofern gezählt.
    /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func scan<H: SearchHooks>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> RangeResult {
        // Strategie einmal je Bereich wählen; die Schleifen werden je Typ spezialisiert.
        try configuration.withGaussianStrategy(ScanWork(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
    }

    /// Direktsuche eines Bereichs, je Gauß-Strategie spezialisiert.
    private struct ScanWork<H: SearchHooks>: GaussianStrategyWork {
        let configuration: BrickSearchConfiguration
        let largestEdges: ClosedRange<Edge>
        let hooks: H

        func run<S: GaussianStrategy>(_ strategy: S.Type) throws -> RangeResult {
            try scan(configuration: configuration, largestEdges: largestEdges, hooks: hooks, strategy: strategy)
        }
    }

    /// Direktsuche mit der Strategie als Typ `S`.
    private static func scan<H: SearchHooks, S: GaussianStrategy>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H, strategy: S.Type) throws -> RangeResult {
        var bricks: [Brick] = []
        var count = 0
        var partners: [Side] = []
        let minimum = configuration.edges.lowerBound
        let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
        var workspace = GaussianSidePairSearch.PartnerWorkspace()
        var blockStart = largestEdges.lowerBound
        while blockStart <= largestEdges.upperBound {
            let blockEnd = blockStart + min(GaussianSidePairSearch.blockSize - 1, largestEdges.upperBound - blockStart)
            let source = S.Factors(block: blockStart...blockEnd, primes: primes)
            for a in blockStart...blockEnd {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                partners.removeAll(keepingCapacity: true)
                GaussianSidePairSearch.forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self) { partner in
                    partners.append(partner.low)
                }
                if hooks.countsTriplets { count += partners.count }
                guard partners.count >= 2 else { continue }
                // Gleiche Reihenfolge wie SidePairCollector: neuer Partner gegen alle früheren.
                for i in 1..<partners.count {
                    try hooks.checkpoint(i)
                    for j in 0..<i where partners[i].perfectFaceDiagonal(with: partners[j]) != nil {
                        bricks.append(Brick(uncheckedPair: LegPair(high: a, low: partners[i].value), c: partners[j]))
                    }
                }
            }
            blockStart = blockEnd + 1
        }
        return RangeResult(largestEdgeRange: largestEdges, bricks: bricks, sidePairCount: hooks.finish(count: count))
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    ///
    /// Die Hook-Variante wird einmal je Lauf gewählt und getrennt spezialisiert.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion ohne globale Vorberechnung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        guard addOns.enabled else {
            return { range in try scan(configuration: configuration, largestEdges: range, hooks: NoHooks()) }
        }
        return { range in try scan(configuration: configuration, largestEdges: range, hooks: RuntimeHooks(addOns, range: range)) }
    }
}
