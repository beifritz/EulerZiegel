/// Seitenpaarsuche durch Skalieren primitiver Euklid-Paare.
enum EuclidSidePairSearch: CountsTriplets, UsesSidePairTable, CountsFilterSteps, SearchesPrimitiveBricks, PreferredSearchPath {
    static let algorithm = BrickSearchAlgorithm.euclid
    static let mode = BrickSearchMode.sidePairs
    static let summary = "MN-Seitenpaare mit gemeinsamer Ziegelsuche"
    static let preparationPhase = "Primitive Seitenpaare erzeugen"
    static let searchPhase = "Skalieren und Suchen"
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
        configuration.primitiveOnly
            ? try primitiveScan(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, primitives: primitives, hooks: hooks)
            : try SidePairTable.scan(largestEdges, source: EuclidScaledPairs(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, primitives: primitives), hooks: hooks)
    }

    /// Primitive Suche (`primitiveOnly`): skaliert die primitiven Paare in den Bereich;
    /// Skalierungen `k ≡ 2 (mod 4)` erzeugen eine Kathete `≡ 2 (mod 4)` und entfallen.
    /// - Parameters:
    ///   - minimum: Kleinste erlaubte Kathete.
    ///   - largestEdges: Bereich der größten Kante.
    ///   - primitives: Primitive Kathetenpaare.
    ///   - hooks: Add-ons; die Tripelzahl zählt die eingetragenen Paare.
    /// - Returns: Anzahl eingetragener Paare, sofern gezählt, und primitive Ziegel.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    private static func primitiveScan<H: SearchHooks>(minimum: Edge, largestEdges: ClosedRange<Edge>, primitives: [LegPair], hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
        var table = PrimitiveSidePairTable(range: largestEdges)
        for (index, pair) in primitives.enumerated() {
            try hooks.step(index, of: primitives.count)
            guard pair.high.value <= largestEdges.upperBound else { continue }
            let first = (largestEdges.lowerBound - 1) / pair.high.value + 1
            let last = largestEdges.upperBound / pair.high.value
            guard first <= last else { continue }
            for scale in first...last where scale & 3 != 2 {
                let low = pair.low.value * scale
                guard low >= minimum else { continue }
                table.add(LegPair(high: pair.high.value * scale, low: low))
            }
            // Nur die Statistik benötigt die zusätzliche Division für die Untergrenze.
            if hooks.countsFilterSteps {
                let lowest = max(first, (minimum - 1) / pair.low.value + 1)
                if lowest <= last {
                    // Anzahl der k ≡ 2 (mod 4) im geschlossenen Intervall.
                    hooks.countFilter(.primitiveSkippedPair, times: (last + 2) / 4 - (lowest + 1) / 4)
                }
            }
        }
        table.countFilterSteps(hooks)
        return (hooks.finish(count: table.count), table.bricks)
    }

    /// Paarquelle: skaliert primitive Kathetenpaare in den Bereich der größten Kante.
    struct EuclidScaledPairs: SidePairSource {
        /// Kleinste erlaubte Kathete.
        let minimum: Edge
        /// Bereich der größten Kante.
        let largestEdges: ClosedRange<Edge>
        /// Einmalig vorbereitete primitive Kathetenpaare.
        let primitives: [LegPair]

        @inline(__always)
        func collect<H: SearchHooks>(into table: inout SidePairTable, hooks: H) throws {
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
                    table.add(LegPair(high: high, low: low), hooks: hooks)
                }
            }
            // Paarprüfungen nachträglich wie bei Gauß: n(n − 1)/2 je Zeile.
            if hooks.countsFilterSteps { hooks.countFilter(.pairCheck, times: table.rows.reduce(0) { $0 + $1.count * ($1.count - 1) / 2 }) }
            hooks.countFilter(.pairHit, times: table.bricks.count)
        }
    }

    /// Primitive Paare einmal je Lauf, mit fester Abbruchprüfung.
    static func prepareRun(_ configuration: BrickSearchConfiguration) throws -> [LegPair] {
        try configuration.withPrimitiveSource(PrimitivePairsWork(maxEdge: configuration.edges.upperBound))
    }

    static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: BrickSearchConfiguration, prepared: [LegPair], hooks: H) throws -> RangeResult {
        let result = try searchSidePairs(configuration: configuration, largestEdges: range, primitives: prepared, hooks: hooks)
        return RangeResult(largestEdgeRange: range, bricks: result.bricks, sidePairCount: result.sidePairCount)
    }

    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try makeFilterCountingWorker(configuration, addOns: addOns)
    }
}
