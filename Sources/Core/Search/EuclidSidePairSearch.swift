/// Seitenpaarsuche durch Skalieren primitiver Euklid-Paare.
enum EuclidSidePairSearch: CountsTriplets, UsesSidePairTable {
    static let algorithm = BrickSearchAlgorithm.euclid
    static let mode = BrickSearchMode.sidePairs
    static let summary = "MN-Seitenpaare mit gemeinsamer Ziegelsuche"
    static var optionAxes: [BrickSearchOptionAxis] { EuclidOptions.axes }

    /// Primitive Paare je Erzeugungsquelle.
    private struct PrimitivePairsWork: PrimitiveSourceWork {
        let maxEdge: Edge
        func run<S: PrimitiveLegPairSource>(_ source: S.Type) throws -> [LegPair] {
            try primitivePairs(maxEdge: maxEdge, source: source)
        }
    }

    /// Sammelt primitive Kathetenpaare über den gemeinsamen Tripelgenerator.
    /// - Parameter maxEdge: Größte erlaubte Kathete.
    /// - Returns: Primitive Paare ohne Skalierungen; beide Katheten liegen innerhalb der Grenze.
    /// - Throws: CancellationError bei Task-Abbruch während der Parametersuche.
    static func primitivePairs(maxEdge: Edge) throws -> [LegPair] {
        try primitivePairs(maxEdge: maxEdge, source: EuclidAllN.self)
    }

    /// Wie oben, mit der Erzeugungsquelle als Typ `S`.
    /// - Parameters:
    ///   - maxEdge: Größte erlaubte Kathete.
    ///   - source: Quelle der primitiven Paare.
    /// - Returns: Primitive Paare mit größerer Kathete `≤ maxEdge` in Quellenreihenfolge.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func primitivePairs<S: PrimitiveLegPairSource>(maxEdge: Edge, source: S.Type) throws -> [LegPair] {
        var pairs: [LegPair] = []
        // Die Kappe begrenzt die Vorabbelegung für primitive Paare.
        pairs.reserveCapacity(min(maxEdge / 5, 1_000_000))
        try S.forEachPrimitive(maxEdge: maxEdge) { pair in
            if pair.high.value <= maxEdge { pairs.append(pair) }
        }
        return pairs
    }

    /// Sucht in einem Bereich größter Kanten.
    /// - Parameters:
    ///   - configuration: Globale Suchgrenzen und Einstellungen.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - primitives: Einmalig vorbereitete primitive Kathetenpaare.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
    /// - Returns: Anzahl der Seitenpaare, sofern gezählt, und Ziegel ohne festgelegte Reihenfolge.
    /// - Throws: CancellationError bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func searchSidePairs<H: SearchHooks>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var pairs = SidePairCollector.SidePairs(repeating: [], count: largestEdges.count)
        var bricks: [Brick] = []
        try scalePairs(configuration: configuration, largestEdges: largestEdges, primitives: primitives,
                       pairs: &pairs, bricks: &bricks, hooks: hooks)
        return (try hooks.finish(pairs: pairs), bricks)
    }

    /// Skaliert primitive Kathetenpaare in den Bereich der größten Kante.
    private static func scalePairs<H: SearchHooks>(configuration: BrickSearchConfiguration, largestEdges: ClosedRange<Edge>, primitives: [LegPair], pairs: inout SidePairCollector.SidePairs, bricks: inout [Brick], hooks: H) throws {
        let minimum = configuration.edges.lowerBound
        for (index, pair) in primitives.enumerated() {
            try hooks.step(index, of: primitives.count)
            // Oberhalb des Bereichs gibt es keinen positiven Skalierungsfaktor.
            guard pair.high.value <= largestEdges.upperBound else { continue }
            let first = (largestEdges.lowerBound - 1) / pair.high.value + 1
            let last = largestEdges.upperBound / pair.high.value
            guard first <= last else { continue }
            for scale in first...last {
                let low = pair.low.value * scale
                guard low >= minimum else { continue }
                let high = pair.high.value * scale
                SidePairCollector.addPair(LegPair(high: high, low: low), firstEdge: largestEdges.lowerBound, pairs: &pairs, bricks: &bricks, hooks: hooks)
            }
        }
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    ///
    /// Die primitiven Paare entstehen einmal je Lauf mit fester Abbruchprüfung;
    /// die Hook-Variante wird einmal gewählt und getrennt spezialisiert.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion mit vorbereiteten primitiven Paaren.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        let primitives = try configuration.withPrimitiveSource(PrimitivePairsWork(maxEdge: configuration.edges.upperBound))
        guard addOns.enabled else {
            return { range in
                let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives, hooks: NoHooks())
                return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
            }
        }
        return { range in
            let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: primitives, hooks: RuntimeHooks(addOns, range: range))
            return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
        }
    }
}
