//
//  EuclidDirectSearch.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  EuclidDirectSearch.swift
//  Search
//
//  Erzeugt skalierte Kathetenpaare und daraus Euler-Bricks.
//

import Foundation

enum EuclidDirectSearch: CountsTriplets {
    static let algorithm = BrickSearchAlgorithm.euclid
    static let mode = BrickSearchMode.direct
    static let summary = "Ursprüngliche Tripelreferenz über einen Tripelgraphen"
    static var optionAxes: [BrickSearchOptionAxis] { EuclidOptions.axes }

    /// Tripelgraph je Erzeugungsquelle.
    private struct PrepareWork: PrimitiveSourceWork {
        let aStart: Edge
        let aEnd: Edge
        func run<S: PrimitiveLegPairSource>(_ source: S.Type) throws -> Prepared {
            try prepare(aStart: aStart, aEnd: aEnd, source: source)
        }
    }

	/// Erzeugt primitive und skalierte Kathetenpaare mit beiden Katheten im A-Bereich.
	/// - Parameters:
	///   - aStart: Kleinster eingeschlossener Kathetenwert.
	///   - aEnd: Endwert für a
    /// - Returns: Liste der generierten Kathetenpaare.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func generateLegPairs(
        aStart: Edge,
        aEnd: Edge
    ) throws -> [LegPair] {
        try generateLegPairs(aStart: aStart, aEnd: aEnd, source: EuclidAllN.self)
    }

    /// Wie oben, mit der Erzeugungsquelle der primitiven Paare als Typ `S`.
    static func generateLegPairs<S: PrimitiveLegPairSource>(
        aStart: Edge,
        aEnd: Edge,
        source: S.Type
    ) throws -> [LegPair] {
		guard aStart > 0, aStart <= aEnd else { return [] }
		var result: Set<LegPair> = []

		try S.forEachPrimitive(maxEdge: aEnd) { primitive in
            try Task.checkCancellation()
			let maximumScale = aEnd / primitive.high.value
            guard maximumScale > 0 else { return }
            // Aufrunden ohne Addition zu aStart: vermeidet einen möglichen Überlauf.
            let minimumScale = max(1, aStart / primitive.low.value + (aStart % primitive.low.value == 0 ? 0 : 1))
            guard minimumScale <= maximumScale else { return }

            for scale in minimumScale...maximumScale {
				let pair = LegPair(
					high: primitive.high.value * scale,
					low: primitive.low.value * scale

				)
				result.insert(pair)
			}
		}

		return result.sorted { ($0.high, $0.low) < ($1.high, $1.low) }
	}

    /// Unveränderlicher Tripelgraph; wird einmal pro Lauf erzeugt und von Workern geteilt.
    struct Prepared: Sendable {
        let connectedLegs: [Side: Set<Side>]
    }

    /// Erzeugt den global begrenzten Tripelgraphen.
    /// - Parameters:
    ///   - aStart: Kleinste Kante für beide Katheten.
    ///   - aEnd: Größte Kante für beide Katheten.
    /// - Returns: Graph mit Partnern pro größter Kathete.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(aStart: Edge, aEnd: Edge) throws -> Prepared {
        try prepare(aStart: aStart, aEnd: aEnd, source: EuclidAllN.self)
    }

    /// Wie oben, mit der Erzeugungsquelle der primitiven Paare als Typ `S`.
    static func prepare<S: PrimitiveLegPairSource>(aStart: Edge, aEnd: Edge, source: S.Type) throws -> Prepared {
        let pairs = try generateLegPairs(
            aStart: aStart, aEnd: aEnd, source: source
        )
        var connectedLegs: [Side: Set<Side>] = [:]
        for (index, pair) in pairs.enumerated() {
            if index & 1023 == 0 { try Task.checkCancellation() }
            // Die Suche fragt Paare nur von der größeren zur kleineren Kathete ab.
			connectedLegs[pair.high, default: []].insert(pair.low)
        }
        return Prepared(connectedLegs: connectedLegs)
    }

    /// Kombiniert nur Ziegel mit größter Kante im Teilbereich; kleinere Partner bleiben global.
    /// - Parameters:
    ///   - prepared: Einmal vorbereiteter globaler Tripelgraph.
    ///   - largestEdges: Disjunkter Teilbereich für die größte Ziegelkante.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion.
    /// - Returns: Eindeutige Ziegel und Tripelcount, sofern gezählt, zugeordnet nach größter Kathete.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
    static func scan<H: SearchHooks>(_ prepared: Prepared, largestEdges: ClosedRange<Edge>, hooks: H) throws -> RangeResult {
        var bricks: [Brick] = []
        var count = 0
        for (index, entry) in prepared.connectedLegs.enumerated() {
            let (a, connected) = entry
            try hooks.step(index, of: prepared.connectedLegs.count)
            guard largestEdges.contains(a.value) else { continue }
            if hooks.countsTriplets { count += connected.count }
            let partners = connected.filter { $0 < a }.sorted(by: >)
            guard partners.count >= 2 else { continue }
            for i in 0..<(partners.count - 1) {
                try hooks.checkpoint(i)
                let b = partners[i]
                for j in (i + 1)..<partners.count {
                    let c = partners[j]
                    if prepared.connectedLegs[b]?.contains(c) == true {
                        bricks.append(Brick(uncheckedA: a.value, b: b.value, c: c.value))
                    }
                }
            }
        }
        return RangeResult(largestEdgeRange: largestEdges, bricks: bricks, sidePairCount: hooks.finish(count: count))
    }

    /// Bereitet die Bereichsfunktion für den Suchlauf vor.
    ///
    /// Der Tripelgraph entsteht einmal je Lauf mit fester Abbruchprüfung;
    /// die Hook-Variante wird einmal gewählt und getrennt spezialisiert.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion mit vorbereitetem Tripelgraphen.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        let prepared = try configuration.withPrimitiveSource(PrepareWork(aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound))
        guard addOns.enabled else {
            return { range in try scan(prepared, largestEdges: range, hooks: NoHooks()) }
        }
        return { range in try scan(prepared, largestEdges: range, hooks: RuntimeHooks(addOns, range: range)) }
    }
}
