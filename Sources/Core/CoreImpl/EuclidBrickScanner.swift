//
//  EuclidBrickScanner.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  EuclidBrickScanner.swift
//  CoreImpl
//
//  Erzeugt skalierte Tripel und daraus Euler-Bricks.
//

import Foundation

struct EuclidBrickScanner {
    /// Synchrone Tripelerzeugung ohne Task-Abbruch.
    static func generateTriplets(aStart: Int, aEnd: Int, bothLegsInRange: Bool = false) -> [Triplet] {
        generateTriplets(aStart: aStart, aEnd: aEnd, bothLegsInRange: bothLegsInRange, checkCancellation: {})
    }

    /// Synchrone Referenz ohne Task-Abbruch.
    static func buildBricks(aStart: Int, aEnd: Int) -> BrickScanResult {
        buildBricks(aStart: aStart, aEnd: aEnd, checkCancellation: {})
    }

	/// Erzeugt primitive und skalierte Tripel mit mindestens einer Kathete im A-Bereich.
	/// - Parameters:
	///   - aStart: Startwert für a (heuristisch auf m/n-Bereich gemappt)
	///   - aEnd: Endwert für a
    ///   - bothLegsInRange: Begrenzt für die Ziegelsuche beide Katheten auf den Bereich.
    ///   - checkCancellation: Prüfung während der Parametersuche und Skalierung.
    /// - Returns: Liste der generierten Tripel.
    /// - Throws: Den Fehler der Abbruchprüfung.
    static func generateTriplets(
        aStart: Int,
        aEnd: Int,
        bothLegsInRange: Bool = false,
        checkCancellation: () throws -> Void
    ) rethrows -> [Triplet] {
		guard aStart > 0, aStart <= aEnd else { return [] }

		let range = aStart...aEnd
		let maximumM = max(2, (aEnd + 1) / 2)
		var generator = EuclidTripletGenerator(mStart: 2, mEnd: maximumM)
		var result: Set<Triplet> = []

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
                if scale & 255 == 0 { try checkCancellation() }
				let triplet = Triplet(
					a: primitive.a * scale,
					b: primitive.b * scale,
					c: primitive.c * scale
				)
				if range.contains(triplet.a) || range.contains(triplet.b) {
					result.insert(triplet)
				}
			}
		}

		return result.sorted { ($0.c, $0.low) < ($1.c, $1.low) }
	}

	/// Erzeugt Euler-Bricks aus drei paarweise pythagoräischen Kanten.
	/// - Parameters:
	///   - aStart: Kleinster eingeschlossener Kantenwert.
	///   - aEnd: Größter eingeschlossener Kantenwert.
    ///   - checkCancellation: Kooperative Prüfung während Erzeugung und Kombination.
    /// - Throws: Den Fehler der Abbruchprüfung.
    /// - Returns: Kanonische Euler-Bricks und Anzahl der für diesen Lauf erzeugten Tripel.
    static func buildBricks(aStart: Int, aEnd: Int, checkCancellation: () throws -> Void) rethrows -> BrickScanResult {
        guard aStart > 0, aStart <= aEnd else {
            return BrickScanResult(bricks: [], tripletCount: 0)
        }

		let range = aStart...aEnd
		let triplets = try generateTriplets(
            aStart: aStart, aEnd: aEnd, bothLegsInRange: true, checkCancellation: checkCancellation
        )
		var connectedLegs: [Int: Set<Int>] = [:]

		for triplet in triplets {
            try checkCancellation()
			connectedLegs[triplet.a, default: []].insert(triplet.b)
			connectedLegs[triplet.b, default: []].insert(triplet.a)
		}

		var bricks: Set<Brick> = []
		for (sharedLeg, connected) in connectedLegs
		where range.contains(sharedLeg) && connected.count >= 2 {
			try checkCancellation()
            let otherLegs = connected.sorted()
			for firstIndex in 0..<(otherLegs.count - 1) {
				for secondIndex in (firstIndex + 1)..<otherLegs.count {
                    if secondIndex & 255 == 0 { try checkCancellation() }
					let firstLeg = otherLegs[firstIndex]
					let secondLeg = otherLegs[secondIndex]
					guard connectedLegs[firstLeg]?.contains(secondLeg) == true
					else {
						continue
					}
					bricks.insert(
						Brick(
							a: sharedLeg,
							b: firstLeg,
							c: secondLeg
						)
					)
				}
			}
		}

		let sortedBricks = bricks.filter {
			range.contains($0.a) && range.contains($0.b) && range.contains($0.c)
		}.sorted {
			($0.a, $0.b, $0.c) < ($1.a, $1.b, $1.c)
		}
        return BrickScanResult(bricks: sortedBricks, tripletCount: triplets.count)
	}
}
