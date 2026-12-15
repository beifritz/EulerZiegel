/// Direkte Gauß-Suche ohne Seitenpaartabelle.
///
/// Zu jeder größten Kante `a` liefert `GaussianSidePairSearch.forEachPartner` alle
/// Partner `b < a` mit `a² + b² = □` auf einmal. Deshalb genügt es, diese Partner
/// in einem wiederverwendeten Puffer zu sammeln und paarweise auf eine ganzzahlige
/// dritte Flächendiagonale zu prüfen. Die Tabelle mit einer Zeile je Kante, die die
/// SidePairs-Suchwege für verstreut eintreffende Paare brauchen, entfällt; der
/// Speicher je Bereich bleibt auf die Partner einer Kante begrenzt.
enum GaussianDirectSearch: CountsTriplets, CountsFilterSteps {
    static let algorithm = BrickSearchAlgorithm.gaussian
    static let mode = BrickSearchMode.direct
    static let summary = "Partner je Kante paarweise prüfen, ohne Seitenpaartabelle"
    static var optionAxes: [BrickSearchOptionAxis] { GaussianOptions.axes + [BrickSelection.axis] }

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
            switch configuration.option(BrickSelection.axis) {
            case "all": try scan(configuration: configuration, largestEdges: largestEdges, hooks: hooks, strategy: strategy, selection: AllBricks.self)
            case "primitive": try scan(configuration: configuration, largestEdges: largestEdges, hooks: hooks, strategy: strategy, selection: PrimitiveBricks.self)
            case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem bricks=\(value)")
            }
        }
    }

    /// Direktsuche mit der Strategie als Typ `S` und der Ziegelauswahl als Typ `P`.
    ///
    /// Mit `PrimitiveBricks` gelten zwei Eigenschaften primitiver Ziegel: genau eine Kante
    /// ist ungerade, und beide geraden Kanten sind durch 4 teilbar (jede teilt sich eine
    /// Fläche mit der ungeraden Kante, deren Skalierung daher ungerade ist). Kanten
    /// `a ≡ 2 (mod 4)` entfallen ganz; bei geradem `a` wird nur ein ungerader mit einem durch
    /// 4 teilbaren Partner geprüft. Treffer mit gemeinsamem ungeraden Faktor werden verworfen.
    private static func scan<H: SearchHooks, S: GaussianStrategy, P: BrickSelectionRule>(
        configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, hooks: H, strategy: S.Type, selection: P.Type
    ) throws -> RangeResult {
        var bricks: [Brick] = []
        var count = 0
        var partners: [Side] = []
        var evenPartners: [Side] = []
        let minimum = configuration.edges.lowerBound
        let primes = S.Factors.needsPrimes ? SegmentedFactorSieve.primes(upTo: Int(integerSquareRoot(UInt64(largestEdges.upperBound)))) : []
        var workspace = GaussianSidePairSearch.PartnerWorkspace()
        var blockStart = largestEdges.lowerBound
        while blockStart <= largestEdges.upperBound {
            let blockEnd = blockStart + min(GaussianSidePairSearch.blockSize - 1, largestEdges.upperBound - blockStart)
            let source = S.Factors(block: blockStart...blockEnd, primes: primes)
            for a in blockStart...blockEnd {
                try hooks.step(a - largestEdges.lowerBound, of: largestEdges.count)
                if P.primitiveOnly && a & 3 == 2 { continue }
                partners.removeAll(keepingCapacity: true)
                if P.primitiveOnly && a & 1 == 0 {
                    try primitivePairs(of: a, source: source, minimum: minimum, workspace: &workspace, odd: &partners, even: &evenPartners,
                                       bricks: &bricks, count: &count, hooks: hooks, strategy: S.self)
                    continue
                }
                GaussianSidePairSearch.forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
                    partners.append(partner)
                }
                if hooks.countsTriplets { count += partners.count }
                hooks.countFilter(.pairCheck, times: partners.count * (partners.count - 1) / 2)
                guard partners.count >= 2 else { continue }
                // Gleiche Reihenfolge wie SidePairTable.add: neuer Partner gegen alle früheren.
                for i in 1..<partners.count {
                    try hooks.checkpoint(i)
                    for j in 0..<i where partners[i].perfectFaceDiagonal(with: partners[j]) != nil {
                        let brick = Brick(uncheckedPair: LegPair(high: a, low: partners[i].value), c: partners[j])
                        if !P.primitiveOnly || brick.isPrimitive { bricks.append(brick) }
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
    @inline(__always) private static func primitivePairs<H: SearchHooks, S: GaussianStrategy>(
        of a: Edge, source: S.Factors, minimum: Edge, workspace: inout GaussianSidePairSearch.PartnerWorkspace,
        odd: inout [Side], even: inout [Side], bricks: inout [Brick], count: inout Int, hooks: H, strategy: S.Type
    ) throws {
        even.removeAll(keepingCapacity: true)
        var total = 0
        GaussianSidePairSearch.forEachPartner(of: a, factors: source.factors(of: a), minimum: minimum, workspace: &workspace, masks: S.Masks.self, hooks: hooks) { partner in
            total += 1
            if partner.value & 1 == 1 { odd.append(partner) } else if partner.value & 3 == 0 { even.append(partner) }
        }
        if hooks.countsTriplets { count += total }
        hooks.countFilter(.pairCheck, times: odd.count * even.count)
        guard !odd.isEmpty && !even.isEmpty else { return }
        for i in odd.indices {
            try hooks.checkpoint(i)
            for e in even where odd[i].perfectFaceDiagonal(with: e) != nil {
                let brick = Brick(uncheckedA: a, b: odd[i].value, c: e.value)
                if brick.isPrimitive { bricks.append(brick) }
            }
        }
    }

    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: BrickSearchConfiguration, prepared: Void, hooks: H) throws -> RangeResult {
        try scan(configuration: configuration, largestEdges: range, hooks: hooks)
    }

    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try makeFilterCountingWorker(configuration, addOns: addOns)
    }
}

/// Auswahl der gemeldeten Ziegel als Typ (Option `bricks`).
protocol BrickSelectionRule {
    /// Ob nur primitive Ziegel gesucht werden.
    static var primitiveOnly: Bool { get }
}

/// Alle Ziegel einschließlich Vielfacher (Standard, `bricks=all`).
enum AllBricks: BrickSelectionRule { static let primitiveOnly = false }
/// Nur primitive Ziegel (`bricks=primitive`); nutzt Paritätseigenschaften zum Überspringen.
enum PrimitiveBricks: BrickSelectionRule { static let primitiveOnly = true }

/// Optionsachse der Ziegelauswahl.
enum BrickSelection {
    static let axis = BrickSearchOptionAxis(key: "bricks", values: ["all", "primitive"], defaultValue: "all",
                                            summary: "Alle Ziegel oder nur primitive (überspringt a ≡ 2 mod 4, prüft je Kante nur ungerade × gerade)")
}
