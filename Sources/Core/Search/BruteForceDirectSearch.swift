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
struct BruteForceDirectSearch {
    /// Nichtwerfende Referenz ohne Task-Abbruch; trennt den Callback-Fehlervertrag.
    static func scan(from lowerBound: Edge, to upperBound: Edge, filters: BrickSearchFilters) -> [Brick] {
        scan(from: lowerBound, to: upperBound, filters: filters, checkCancellation: {})
    }

    /// Prüft Kantenkombinationen direkt; ohne Callback erfolgt keine Abbruchprüfung.
    /// - Parameters:
    ///   - lowerBound: Kleinste positive Kante.
    ///   - upperBound: Größte Kante.
    ///   - filters: Optionale Paritäts- und Residuenfilter.
    ///   - largestEdges: Optionaler Teilbereich für a; b und c behalten die globalen Grenzen.
    ///   - checkCancellation: Kooperative Abbruchprüfung.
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
		guard lowerBound > 0, lowerBound < upperBound, upperBound - lowerBound >= 2 else { return [] }

		var bricks: [Brick] = []

        let first = max(lowerBound + 2, largestEdges?.lowerBound ?? lowerBound)
        let last = min(upperBound, largestEdges?.upperBound ?? upperBound)
        guard first <= last else { return [] }
        for a in first...last {
            try checkCancellation()
            if (a - first) & 255 == 0 {
                progress?(Double(a - first) / Double(last - first + 1))
            }
			guard let aSquare = square(of: a) else { continue }
			let bRange = lowerBound..<a
			let bStep = filters.contains(.parity) && a.isOdd ? 2 : 1
			let bStart =
				bStep == 2
				? firstEven(in: bRange)
				: bRange.lowerBound

			guard let bStart else { continue }

			for b in stride(from: bStart, to: bRange.upperBound, by: bStep) {
				guard let bSquare = square(of: b) else { continue }
				guard hasIntegralDiagonal(aSquare, bSquare, filters: filters) else { continue }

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
                    guard let cSquare = square(of: c) else { continue }
					guard hasIntegralDiagonal(aSquare, cSquare, filters: filters) else {
						continue
					}
					guard hasIntegralDiagonal(bSquare, cSquare, filters: filters) else {
						continue
					}

					bricks.append(Brick(a: a, b: b, c: c))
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

	private static func square(of value: Edge) -> SquareSum? {
        guard value >= 0, value <= EulerCore.maximumEdge else { return nil }
        let edge = SquareSum(value)
        return edge * edge
    }

	private static func hasIntegralDiagonal(_ lhsSquare: SquareSum, _ rhsSquare: SquareSum, filters: BrickSearchFilters)
		-> Bool
	{
		let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
		return !sumOverflow && filters.allowsSquareCandidate(sum) && integralDiagonal(squareSum: sum) != nil
	}
}

extension Int {
	fileprivate var isOdd: Bool { self & 1 == 1 }
}
