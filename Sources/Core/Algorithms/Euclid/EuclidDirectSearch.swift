//
//  Euclid.DirectSearch.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

import Foundation

extension Euclid {
    /// Direkte Euklid-Suche über einen global vorbereiteten Tripelgraphen.
    ///
    /// Die Vorbereitung erzeugt alle skalierten Kathetenpaare im Suchbereich; jeder
    /// Bereich kombiniert daraus die Ziegel seiner größten Kanten.
    enum DirectSearch: CountsTriplets {
        static let algorithm = EulerCore.Algorithm.euclid
        static let mode = EulerCore.Mode.direct
        static let summary = String(localized: "Ursprüngliche Tripelreferenz über einen Tripelgraphen", bundle: #bundle)
        static let preparationPhase = String(localized: "Tripelgraph erzeugen", bundle: #bundle)
        static var optionAxes: [EulerCore.OptionAxis] { Euclid.Options.axes }

        /// Tripelgraph je Erzeugungsquelle.
        private struct PrepareWork: Euclid.PrimitiveSourceWork {
            let aStart: Edge
            let aEnd: Edge
            func run<S: Euclid.PrimitiveLegPairSource>(_ source: S.Type) throws -> Prepared {
                try prepare(aStart: aStart, aEnd: aEnd, source: source)
            }
        }

        /// Erzeugt primitive und skalierte Kathetenpaare mit beiden Katheten im A-Bereich.
        /// - Parameters:
        ///   - aStart: Kleinster eingeschlossener Kathetenwert.
        ///   - aEnd: Größter eingeschlossener Kathetenwert.
        ///   - source: Erzeugungsquelle der primitiven Paare als Typ `S`.
        /// - Returns: Kathetenpaare, sortiert nach größerer, dann kleinerer Kathete.
        /// - Throws: `CancellationError` bei Task-Abbruch.
        static func generateLegPairs<S: Euclid.PrimitiveLegPairSource>(
            aStart: Edge,
            aEnd: Edge,
            source: S.Type
        ) throws -> [LegPair] {
            // Grenzen prüft EulerCore.Configuration.
            assert(aStart >= 1 && aStart <= aEnd)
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
        ///   - source: Erzeugungsquelle der primitiven Paare als Typ `S`.
        /// - Returns: Graph mit Partnern pro größter Kathete.
        /// - Throws: `CancellationError` bei Task-Abbruch.
        static func prepare<S: Euclid.PrimitiveLegPairSource>(aStart: Edge, aEnd: Edge, source: S.Type) throws -> Prepared {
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
        /// - Returns: Alle Ziegel (der Dispatcher filtert die primitiven) und Tripelzahl ohne Kathete
        ///   `≡ 2 (mod 4)`, sofern gezählt, zugeordnet nach größter Kathete.
        /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
        static func scan<H: SearchHooks>(_ prepared: Prepared, largestEdges: ClosedRange<Edge>, hooks: H) throws -> RangeResult {
            var bricks: [Brick] = []
            var count = 0
            for (index, entry) in prepared.connectedLegs.enumerated() {
                let (a, connected) = entry
                try hooks.step(index, of: prepared.connectedLegs.count)
                guard largestEdges.contains(a.value) else { continue }
                // Tripel wie bei den Schnellpfaden: ohne Kathete ≡ 2 (mod 4), die kein primitiver Ziegel enthält.
                if hooks.countsTriplets && a.value & 3 != 2 { count += connected.reduce(0) { $0 + ($1.value & 3 != 2 ? 1 : 0) } }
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

        /// Tripelgraph einmal je Lauf, mit fester Abbruchprüfung.
        static func prepareRun(_ configuration: EulerCore.Configuration) throws -> Prepared {
            try configuration.withPrimitiveSource(PrepareWork(aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound))
        }

        static func scanRange<H: SearchHooks>(_ range: ClosedRange<Edge>, configuration: EulerCore.Configuration, prepared: Prepared, hooks: H) throws -> RangeResult {
            try scan(prepared, largestEdges: range, hooks: hooks)
        }

        static func prepare(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) throws -> RangeWorker {
            try makeWorker(configuration, addOns: addOns)
        }
    }
}
