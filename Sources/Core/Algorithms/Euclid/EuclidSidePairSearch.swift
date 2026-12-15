/// Seitenpaarsuche durch Skalieren primitiver Euklid-Paare.
enum EuclidSidePairSearch: CountsTriplets, UsesSidePairTable {
    static let algorithm = BrickSearchAlgorithm.euclid
    static let mode = BrickSearchMode.sidePairs
    static let summary = "MN-Seitenpaare mit gemeinsamer Ziegelsuche"
    static let preparationPhase = "Primitive Seitenpaare erzeugen"
    static let searchPhase = "Skalieren und Suchen"
    static var optionAxes: [BrickSearchOptionAxis] { EuclidOptions.axes + [BrickSelection.axis] }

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
        switch configuration.option(BrickSelection.axis) {
        case "all":
            try SidePairTable.scan(largestEdges, source: EuclidScaledPairs(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, primitives: primitives), hooks: hooks)
        case "primitive":
            try PrimitivePairTable.scan(minimum: configuration.edges.lowerBound, largestEdges: largestEdges, primitives: primitives, hooks: hooks)
        case let value: preconditionFailure("Geprüfte Konfiguration mit unbekanntem bricks=\(value)")
        }
    }

    /// Seitenpaartabelle nur für primitive Ziegel (`bricks=primitive`).
    ///
    /// In einem primitiven Ziegel ist genau eine Kante ungerade, beide geraden sind durch 4
    /// teilbar. Skalierungen `k ≡ 2 (mod 4)` erzeugen eine Kathete `≡ 2 (mod 4)` und entfallen.
    /// Jede Zeile führt ungerade und gerade Partner getrennt; ein neuer Partner wird nur gegen
    /// die Unterzeile geprüft, mit der genau eine ungerade Kante entsteht. Treffer mit
    /// gemeinsamem ungeradem Faktor werden verworfen.
    struct PrimitivePairTable {
        let firstEdge: Edge
        var odd: [[Side]]
        var even: [[Side]]
        var bricks: [Brick] = []
        var count = 0

        init(range: ClosedRange<Edge>) {
            firstEdge = range.lowerBound
            odd = [[Side]](repeating: [], count: range.count)
            even = [[Side]](repeating: [], count: range.count)
        }

        /// Ergänzt ein Seitenpaar und prüft es gegen die passende Unterzeile.
        /// - Parameter pair: Gültiges Seitenpaar ohne Kathete `≡ 2 (mod 4)`.
        @inline(__always)
        mutating func add(_ pair: LegPair) {
            let index = pair.high.value - firstEdge
            count += 1
            let lowIsOdd = pair.low.value & 1 == 1
            // Ungerades a oder ungerader neuer Partner: Gegenstück gerade; sonst ungerade.
            if pair.high.value & 1 == 1 || lowIsOdd {
                check(pair, against: even[index])
            } else {
                check(pair, against: odd[index])
            }
            if lowIsOdd { odd[index].append(pair.low) } else { even[index].append(pair.low) }
        }

        @inline(__always)
        private mutating func check(_ pair: LegPair, against partners: [Side]) {
            for partner in partners where pair.low.perfectFaceDiagonal(with: partner) != nil {
                let brick = Brick(uncheckedPair: pair, c: partner)
                if brick.isPrimitive { bricks.append(brick) }
            }
        }

        /// Skaliert die primitiven Paare in den Bereich, ohne `k ≡ 2 (mod 4)`.
        /// - Parameters:
        ///   - minimum: Kleinste erlaubte Kathete.
        ///   - largestEdges: Bereich der größten Kante.
        ///   - primitives: Primitive Kathetenpaare.
        ///   - hooks: Add-ons; die Tripelzahl zählt die eingetragenen Paare.
        /// - Returns: Anzahl eingetragener Paare, sofern gezählt, und primitive Ziegel.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func scan<H: SearchHooks>(minimum: Edge, largestEdges: ClosedRange<Edge>, primitives: [LegPair], hooks: H) throws -> (sidePairCount: Int?, bricks: [Brick]) {
            var table = PrimitivePairTable(range: largestEdges)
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
            }
            return (hooks.finish(count: table.count), table.bricks)
        }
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
        try makeWorker(configuration, addOns: addOns)
    }
}
