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

struct EuclidDirectSearch {
    /// Synchrone Kathetenpaarerzeugung ohne Task-Abbruch.
    static func generateLegPairs(aStart: Int, aEnd: Int, bothLegsInRange: Bool = false) -> [LegPair] {
        generateLegPairs(aStart: aStart, aEnd: aEnd, bothLegsInRange: bothLegsInRange, checkCancellation: {})
    }

    /// Synchrone Referenz ohne Task-Abbruch.
    static func buildBricks(aStart: Int, aEnd: Int) -> BrickSearchResult {
        buildBricks(aStart: aStart, aEnd: aEnd, checkCancellation: {})
    }

	/// Erzeugt primitive und skalierte Kathetenpaare mit mindestens einer Kathete im A-Bereich.
	/// - Parameters:
	///   - aStart: Kleinster eingeschlossener Kathetenwert.
	///   - aEnd: Endwert für a
    ///   - bothLegsInRange: Begrenzt für die Ziegelsuche beide Katheten auf den Bereich.
    ///   - checkCancellation: Prüfung während der Parametersuche und Skalierung.
    /// - Returns: Liste der generierten Kathetenpaare.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func generateLegPairs(
        aStart: Int,
        aEnd: Int,
        bothLegsInRange: Bool = false,
        checkCancellation: () throws -> Void
    ) rethrows -> [LegPair] {
		guard aStart > 0, aStart <= aEnd else { return [] }

		let range = aStart...aEnd
		let maximumM = max(2, (aEnd + 1) / 2)
		var generator = EuclidLegPairGenerator(mStart: 2, mEnd: maximumM)
		var result: Set<LegPair> = []

		while let primitive = try generator.next(checkCancellation: checkCancellation) {
            try checkCancellation()
            let maximumScale = aEnd / (bothLegsInRange ? primitive.high : primitive.low)
            guard maximumScale > 0 else { continue }
            // Aufrunden ohne Addition zu aStart: vermeidet einen möglichen Überlauf.
            let minimumScale = bothLegsInRange
                ? max(1, aStart / primitive.low + (aStart % primitive.low == 0 ? 0 : 1))
                : 1
            guard minimumScale <= maximumScale else { continue }

            for scale in minimumScale...maximumScale {
				let pair = LegPair(
					high: primitive.high * scale,
					low: primitive.low * scale

				)
				if bothLegsInRange || range.contains(pair.high) || range.contains(pair.low) {
					result.insert(pair)
				}
			}
		}

		return result.sorted { ($0.high, $0.low) < ($1.high, $1.low) }
	}

	/// Erzeugt Euler-Bricks aus drei paarweise pythagoräischen Kanten.
	/// - Parameters:
	///   - aStart: Kleinster eingeschlossener Kantenwert.
	///   - aEnd: Größter eingeschlossener Kantenwert.
    ///   - checkCancellation: Kooperative Prüfung während Erzeugung und Kombination.
    /// - Throws: Den Fehler der Abbruchprüfung.
    /// - Returns: Kanonische Euler-Bricks und Anzahl der für diesen Lauf erzeugten Tripel.
    static func buildBricks(aStart: Int, aEnd: Int, checkCancellation: () throws -> Void) rethrows -> BrickSearchResult {
        guard aStart > 0, aStart <= aEnd else {
            return BrickSearchResult(bricks: [], tripletCount: 0)
        }

        let prepared = try prepare(aStart: aStart, aEnd: aEnd, checkCancellation: checkCancellation)
        let result = try scan(prepared, largestEdges: aStart...aEnd, checkCancellation: checkCancellation)
        return BrickSearchResult(bricks: result.bricks, tripletCount: result.sidePairCount)
    }

    /// Unveränderlicher Tripelgraph; wird einmal pro Lauf erzeugt und von Workern geteilt.
    struct Prepared: Sendable {
        let connectedLegs: [Int: Set<Int>]
        let countsByLargestLeg: [Int: Int]
    }

    /// Erzeugt den global begrenzten Tripelgraphen mit eindeutig zuordenbaren Counts.
    /// - Parameters:
    ///   - aStart: Kleinste Kante für beide Katheten.
    ///   - aEnd: Größte Kante für beide Katheten.
    ///   - filters: Optionale Prüfungen skalierter Kathetenpaare vor dem Grapheneintrag.
    ///   - checkCancellation: Kooperative Abbruchprüfung.
    /// - Returns: Graph und Tripelanzahl pro größter Kathete.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func prepare(aStart: Int, aEnd: Int, filters: BrickSearchFilters = [], checkCancellation: () throws -> Void) rethrows -> Prepared {
        let pairs = try generateLegPairs(
            aStart: aStart, aEnd: aEnd, bothLegsInRange: true, checkCancellation: checkCancellation
        )
        var connectedLegs: [Int: Set<Int>] = [:]
        var counts: [Int: Int] = [:]
        for pair in pairs {
            try checkCancellation()
            // Für korrekt erzeugte Tripel redundant; einheitlich mit MN/SidePairs.
            if !filters.isEmpty {
                guard filters.allowsParity(pair.high, pair.low) else { continue }
                if filters.contains(.residues),
                   !filters.allowsSquareCandidate(pair.high * pair.high + pair.low * pair.low) { continue }
            }
            // Die Suche fragt Paare nur von der größeren zur kleineren Kathete ab.
            connectedLegs[pair.high, default: []].insert(pair.low)
            counts[pair.high, default: 0] += 1
        }
        return Prepared(connectedLegs: connectedLegs, countsByLargestLeg: counts)
    }

    /// Kombiniert nur Ziegel mit größter Kante im Teilbereich; kleinere Partner bleiben global.
    /// - Parameters:
    ///   - prepared: Einmal vorbereiteter globaler Tripelgraph.
    ///   - largestEdges: Disjunkter Teilbereich für die größte Ziegelkante.
    ///   - checkCancellation: Kooperative Abbruchprüfung.
    /// - Returns: Eindeutige Ziegel und Tripelcount, zugeordnet nach größter Kathete.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func scan(_ prepared: Prepared, largestEdges: ClosedRange<Int>,
                     checkCancellation: () throws -> Void,
                     progress: ((Double) -> Void)? = nil) rethrows -> RangeResult {
        var bricks: [Brick] = []
        var count = 0
        for (index, entry) in prepared.connectedLegs.enumerated() {
            let (a, connected) = entry
            try checkCancellation()
            if index & 255 == 0 { progress?(Double(index) / Double(prepared.connectedLegs.count)) }
            guard largestEdges.contains(a) else { continue }
            count += prepared.countsByLargestLeg[a, default: 0]
            let partners = connected.filter { $0 < a }.sorted(by: >)
            guard partners.count >= 2 else { continue }
            for i in 0..<(partners.count - 1) {
                try checkCancellation()
                let b = partners[i]
                for j in (i + 1)..<partners.count {
                    let c = partners[j]
                    if prepared.connectedLegs[b]?.contains(c) == true {
                        bricks.append(Brick(a: a, b: b, c: c))
                    }
                }
            }
        }
        return RangeResult(largestEdgeRange: largestEdges, bricks: bricks.sorted(), sidePairCount: count)
    }
}
