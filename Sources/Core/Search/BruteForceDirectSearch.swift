//
//  BruteForceDirectSearch.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 13.10.26.
//

/// Eine absichtlich direkte Referenzsuche über alle drei Kanten.
///
/// Die Schleifen erzeugen ausschließlich kanonische Kombinationen
/// `a > b > c`. Dadurch entstehen keine Duplikate.
enum BruteForceDirectSearch {
    /// Prüft Kantenkombinationen direkt und ruft die Abbruchprüfung auf.
    /// - Parameters:
    ///   - lowerBound: Kleinste positive Kante.
    ///   - upperBound: Größte Kante.
    ///   - filters: Optionale Paritäts- und Residuenfilter.
    ///   - largestEdges: Optionaler Teilbereich für a; b und c behalten die globalen Grenzen.
    ///   - checkCancellation: Kooperative Abbruchprüfung.
    ///   - progress: Optionaler Arbeitsstand des Teilbereichs.
    /// - Returns: Kanonisch sortierte Ziegel.
    /// - Throws: Den Fehler der Abbruchprüfung.
	static func scan(
		from lowerBound: Edge,
		to upperBound: Edge,
		filters: BrickSearchFilters,
        largestEdges: ClosedRange<Edge>? = nil,
        checkCancellation: () throws -> Void,
        progress: ((Double) -> Void)? = nil
	) rethrows -> [Brick] {
		guard lowerBound > 0, lowerBound < upperBound, upperBound <= EulerCore.maximumEdge,
              upperBound - lowerBound >= 2 else { return [] }

		var bricks: [Brick] = []

        let first = max(lowerBound + 2, largestEdges?.lowerBound ?? lowerBound)
        let last = min(upperBound, largestEdges?.upperBound ?? upperBound)
        guard first <= last else { return [] }
        for a in first...last {
            try checkCancellation()
            if (a - first) & 255 == 0 {
                progress?(Double(a - first) / Double(last - first + 1))
            }
			let aSide = Side(a)
            let aSquare = aSide.square
			let bRange = lowerBound..<a
			let bStep = filters.contains(.parity) && a.isOdd ? 2 : 1
			let bStart =
				bStep == 2
				? firstEven(in: bRange)
				: bRange.lowerBound

			guard let bStart else { continue }

			for b in stride(from: bStart, to: bRange.upperBound, by: bStep) {
				let bSide = Side(b)
                let bSquare = bSide.square
				guard hasPerfectFaceDiagonal(aSquare, bSquare, filters: filters) else { continue }

				let cRange = lowerBound..<b
				let requiresEvenC =
					filters.contains(.parity) && (a.isOdd || b.isOdd)
				let cStep = requiresEvenC ? 2 : 1
				let cStart =
					requiresEvenC
					? firstEven(in: cRange)
					: cRange.lowerBound

				guard let cStart else { continue }

				for c in stride(
					from: cStart,
					to: cRange.upperBound,
					by: cStep
				) {
                    let cSide = Side(c)
                    let cSquare = cSide.square
					guard hasPerfectFaceDiagonal(aSquare, cSquare, filters: filters) else {
						continue
					}
					guard hasPerfectFaceDiagonal(bSquare, cSquare, filters: filters) else {
						continue
					}

					bricks.append(Brick(uncheckedA: aSide.value, b: bSide.value, c: cSide.value))
				}
			}
		}

		return bricks
	}

	private static func firstEven(in range: Range<Edge>) -> Edge? {
		guard !range.isEmpty else { return nil }
		let first =
			range.lowerBound.isOdd ? range.lowerBound + 1 : range.lowerBound
		return first < range.upperBound ? first : nil
	}

	private static func hasPerfectFaceDiagonal(_ lhsSquare: SquareSum, _ rhsSquare: SquareSum, filters: BrickSearchFilters)
		-> Bool
	{
		let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
		return !sumOverflow && filters.allowsSquareCandidate(sum) && perfectSquareRoot(sum) != nil
	}
}

extension Int {
	fileprivate var isOdd: Bool { self & 1 == 1 }
}
