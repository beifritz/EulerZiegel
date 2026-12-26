extension Gaussian {
    /// Direkte Gauß-Suche ohne Seitenpaartabelle.
    ///
    /// Zu jeder größten Kante `a` liefert `Gaussian.SidePairSearch.forEachPartner` alle
    /// Partner `b < a` mit `a² + b² = □` auf einmal. Deshalb genügt es, diese Partner
    /// in einem wiederverwendeten Puffer zu sammeln und paarweise auf eine ganzzahlige
    /// dritte Flächendiagonale zu prüfen. Die Tabelle mit einer Zeile je Kante, die die
    /// SidePairs-Suchwege für verstreut eintreffende Paare brauchen, entfällt; der
    /// Speicher je Bereich bleibt auf die Partner einer Kante begrenzt.
    enum DirectSearch: CountsTriplets, CountsFilterSteps, SearchesPrimitiveBricks, PreferredSearchPath {
        static let filterGroups: [EulerCore.FilterGroup] = [.gaussian, .skippedEdgesAndPairs]
        static let algorithm = EulerCore.Algorithm.gaussian
        static let mode = EulerCore.Mode.direct
        static let summary = "Partner je Kante paarweise prüfen, ohne Seitenpaartabelle"
        static var optionAxes: [EulerCore.OptionAxis] { Gaussian.Options.axes }

        /// Sucht in einem Bereich größter Kanten.
        /// - Parameters:
        ///   - configuration: Globale Suchgrenzen und Einstellungen.
        ///   - largestEdges: Bereich der größten Kante.
        ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
        /// - Returns: Bereichsergebnis mit Ziegeln ohne festgelegte Reihenfolge und
        ///   Tripelzahl, sofern gezählt.
        /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func scan<H: SearchHooks>(configuration: EulerCore.Configuration, largestEdges: ClosedRange<Edge>, hooks: H) throws -> RangeResult {
            // Strategie einmal je Bereich wählen; die Schleifen werden je Typ spezialisiert.
            try configuration.withGaussianStrategy(ScanWork(configuration: configuration, largestEdges: largestEdges, hooks: hooks))
        }

        /// Direktsuche eines Bereichs, je Gauß-Strategie spezialisiert.
        private struct ScanWork<H: SearchHooks>: Gaussian.StrategyWork {
            let configuration: EulerCore.Configuration
            let largestEdges: ClosedRange<Edge>
            let hooks: H

            func run<S: Gaussian.Strategy>(_ strategy: S.Type) throws -> RangeResult {
                try scan(configuration: configuration, largestEdges: largestEdges, hooks: hooks, strategy: strategy)
            }
        }

        /// Direktsuche primitiver Ziegel mit der Strategie als Typ `S`.
        ///
        /// Es gelten zwei Eigenschaften primitiver Ziegel: genau eine Kante
        /// ist ungerade, und beide geraden Kanten sind durch 4 teilbar (jede teilt sich eine
        /// Fläche mit der ungeraden Kante, deren Skalierung daher ungerade ist). Kanten
        /// `a ≡ 2 (mod 4)` entfallen ganz; bei geradem `a` wird nur ein ungerader mit einem durch
        /// 4 teilbaren Partner geprüft. Treffer mit gemeinsamem ungeraden Faktor werden verworfen.
        private static func scan<H: SearchHooks, S: Gaussian.Strategy>(
            configuration: EulerCore.Configuration, largestEdges: ClosedRange<Edge>, hooks: H, strategy: S.Type
        ) throws -> RangeResult {
            var bricks: [Brick] = []
            var count = 0
            var partners: [Side] = []
            var evenPartners: [Side] = []
            let minimum = configuration.edges.lowerBound
            let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
            var workspace = Gaussian.SidePairSearch.PartnerWorkspace()
            var blockStart = largestEdges.lowerBound
            while blockStart <= largestEdges.upperBound {
                let blockEnd = blockStart + min(Gaussian.SidePairSearch.blockSize - 1, largestEdges.upperBound - blockStart)
                let source = S.Factors(block: blockStart...blockEnd, primes: primes)
                for a in blockStart...blockEnd {
                    try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                    if a & 3 == 2 {
                        hooks.countFilter(.primitiveSkippedEdge)
                        hooks.countCombinations(.primitive, combinations(below: a, minimum: minimum))
                        continue
                    }
                    partners.removeAll(keepingCapacity: true)
                    if a & 1 == 0 {
                        try primitivePairs(of: a, source: source, minimum: minimum, workspace: &workspace, odd: &partners, even: &evenPartners,
                                           bricks: &bricks, count: &count, hooks: hooks, strategy: S.self)
                        continue
                    }
                    Gaussian.SidePairSearch.forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
                        partners.append(partner)
                    }
                    if hooks.countsTriplets { count += partners.count }
                    hooks.countFilter(.pairCheck, times: partners.count * (partners.count - 1) / 2)
                    guard partners.count >= 2 else { continue }
                    // Ungerades a: alle Partner gerade; neuer Partner gegen alle früheren.
                    for i in 1..<partners.count {
                        try hooks.checkpoint(i)
                        for j in 0..<i where partners[i].perfectFaceDiagonal(with: partners[j]) != nil {
                            let brick = Brick(uncheckedPair: LegPair(high: a, low: partners[i].value), c: partners[j])
                            if brick.isPrimitive { bricks.append(brick) } else { hooks.countFilter(.nonPrimitiveHit) }
                        }
                    }
                }
                blockStart = blockEnd + 1
            }
            hooks.countFilter(.pairHit, times: bricks.count)
            return RangeResult(largestEdgeRange: largestEdges, bricks: bricks, sidePairCount: hooks.finish(count: count))
        }

        /// Prüft bei geradem `a` nur Paare aus einem ungeraden und einem durch 4 teilbaren Partner.
        /// - Parameters:
        ///   - a: Gerade größte Kante, `a ≡ 0 (mod 4)`.
        ///   - source: Faktorquelle des Blocks.
        ///   - minimum: Untergrenze aller Kanten.
        ///   - workspace: Wiederverwendeter Arbeitsspeicher der Partnererzeugung.
        ///   - odd: Puffer der ungeraden Partner.
        ///   - even: Puffer der durch 4 teilbaren Partner.
        ///   - bricks: Gefundene primitive Ziegel.
        ///   - count: Tripelzahl, sofern gezählt.
        ///   - hooks: Add-ons.
        ///   - strategy: Gauß-Strategie.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        @inline(__always) private static func primitivePairs<H: SearchHooks, S: Gaussian.Strategy>(
            of a: Edge, source: S.Factors, minimum: Edge, workspace: inout Gaussian.SidePairSearch.PartnerWorkspace,
            odd: inout [Side], even: inout [Side], bricks: inout [Brick], count: inout Int, hooks: H, strategy: S.Type
        ) throws {
            even.removeAll(keepingCapacity: true)
            Gaussian.SidePairSearch.forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
                if partner.value & 1 == 1 {
                    odd.append(partner)
                } else if partner.value & 3 == 0 {
                    even.append(partner)
                } else {
                    hooks.countFilter(.primitiveSkippedPair)
                    hooks.countCombinations(.primitive, partner.value - minimum)
                }
            }
            let kept = odd.count + even.count
            if hooks.countsTriplets { count += kept }
            hooks.countFilter(.pairCheck, times: odd.count * even.count)
            hooks.countFilter(.primitiveSavedPairCheck, times: kept * (kept - 1) / 2 - odd.count * even.count)
            guard !odd.isEmpty && !even.isEmpty else { return }
            for i in odd.indices {
                try hooks.checkpoint(i)
                for e in even where odd[i].perfectFaceDiagonal(with: e) != nil {
                    let brick = Brick(uncheckedA: a, b: odd[i].value, c: e.value)
                    if brick.isPrimitive { bricks.append(brick) } else { hooks.countFilter(.nonPrimitiveHit) }
                }
            }
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Void, hooks: H) throws -> RangeResult {
            try scan(configuration: configuration, largestEdges: range, hooks: hooks)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeFilterCountingWorker(configuration, addOns: addOns)
        }
    }
}
