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

enum EuclidDirectSearch {
	/// Erzeugt primitive und skalierte Kathetenpaare mit beiden Katheten im A-Bereich.
	/// - Parameters:
	///   - aStart: Kleinster eingeschlossener Kathetenwert.
	///   - aEnd: Endwert für a
    ///   - checkCancellation: Prüfung während der Parametersuche und Skalierung.
    /// - Returns: Liste der generierten Kathetenpaare.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func generateLegPairs(
        aStart: Edge,
        aEnd: Edge,
        checkCancellation: () throws -> Void
    ) rethrows -> [LegPair] {
		guard aStart > 0, aStart <= aEnd else { return [] }

		let maximumM = max(2, (aEnd + 1) / 2)
		var generator = EuclidLegPairGenerator(mStart: 2, mEnd: maximumM)
		var result: Set<LegPair> = []

		while let primitive = try generator.next(checkCancellation: checkCancellation) {
            try checkCancellation()
			let maximumScale = aEnd / primitive.high.value
            guard maximumScale > 0 else { continue }
            // Aufrunden ohne Addition zu aStart: vermeidet einen möglichen Überlauf.
            let minimumScale = max(1, aStart / primitive.low.value + (aStart % primitive.low.value == 0 ? 0 : 1))
            guard minimumScale <= maximumScale else { continue }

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
    ///   - checkCancellation: Kooperative Abbruchprüfung.
    /// - Returns: Graph mit Partnern pro größter Kathete.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func prepare(aStart: Edge, aEnd: Edge, checkCancellation: () throws -> Void) rethrows -> Prepared {
        let pairs = try generateLegPairs(
            aStart: aStart, aEnd: aEnd, checkCancellation: checkCancellation
        )
        var connectedLegs: [Side: Set<Side>] = [:]
        for (index, pair) in pairs.enumerated() {
            if index & 1023 == 0 { try checkCancellation() }
            // Die Suche fragt Paare nur von der größeren zur kleineren Kathete ab.
			connectedLegs[pair.high, default: []].insert(pair.low)
        }
        return Prepared(connectedLegs: connectedLegs)
    }

    /// Kombiniert nur Ziegel mit größter Kante im Teilbereich; kleinere Partner bleiben global.
    /// - Parameters:
    ///   - prepared: Einmal vorbereiteter globaler Tripelgraph.
    ///   - largestEdges: Disjunkter Teilbereich für die größte Ziegelkante.
    ///   - checkCancellation: Kooperative Abbruchprüfung.
    ///   - progress: Optionale Rückmeldung des Arbeitsstands im Bereich.
    ///   - countTriplets: Ob die Tripelzahl erfasst werden soll.
    /// - Returns: Eindeutige Ziegel und Tripelcount, zugeordnet nach größter Kathete.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func scan(_ prepared: Prepared, largestEdges: ClosedRange<Edge>,
                     checkCancellation: () throws -> Void,
                     progress: ((Double) -> Void)? = nil, countTriplets: Bool = true) rethrows -> RangeResult {
        var bricks: [Brick] = []
        var count = 0
        for (index, entry) in prepared.connectedLegs.enumerated() {
            let (a, connected) = entry
            if index & 1023 == 0 { try checkCancellation() }
            if index & 255 == 0 { progress?(Double(index) / Double(prepared.connectedLegs.count)) }
            guard largestEdges.contains(a.value) else { continue }
            if countTriplets { count += connected.count }
            let partners = connected.filter { $0 < a }.sorted(by: >)
            guard partners.count >= 2 else { continue }
            for i in 0..<(partners.count - 1) {
                if i & 255 == 0 { try checkCancellation() }
                let b = partners[i]
                for j in (i + 1)..<partners.count {
                    let c = partners[j]
                    if prepared.connectedLegs[b]?.contains(c) == true {
                        bricks.append(Brick(uncheckedA: a.value, b: b.value, c: c.value))
                    }
                }
            }
        }
        return RangeResult(largestEdgeRange: largestEdges, bricks: bricks, sidePairCount: countTriplets ? count : nil)
    }
}
