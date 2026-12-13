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
enum BruteForceDirectSearch: CountsFilterSteps {
    static let algorithm = BrickSearchAlgorithm.bruteForce
    static let mode = BrickSearchMode.direct
    static let summary = "Direkte Kantenkombinationen"
    static var optionAxes: [BrickSearchOptionAxis] { BruteForceOptions.axes }

    /// Prüft Kantenkombinationen direkt und ruft die Abbruchprüfung auf.
    /// - Parameters:
    ///   - lowerBound: Kleinste positive Kante.
    ///   - upperBound: Größte Kante.
    ///   - options: Optionen `parity` und `residues`; fehlende Achsen gelten als `off`.
    ///   - largestEdges: Optionaler Teilbereich für a; b und c behalten die globalen Grenzen.
    ///   - hooks: Add-ons; `NoHooks` ergibt die Grundfunktion. Enthält danach die Filterstatistik.
    /// - Returns: Kanonisch sortierte Ziegel.
    /// - Throws: `CancellationError` bei Task-Abbruch, sofern die Hooks ihn prüfen.
	static func scan<H: SearchHooks>(
		from lowerBound: Edge,
		to upperBound: Edge,
		options: BrickSearchOptions = [:],
        largestEdges: ClosedRange<Edge>? = nil,
        hooks: H
	) throws -> [Brick] {
        // Filtertyp einmal je Bereich wählen; die Schleifen werden je Typ spezialisiert.
        try BruteForceOptions.withFilter(options, Scan(lowerBound: lowerBound, upperBound: upperBound, largestEdges: largestEdges, hooks: hooks))
    }

    /// Direktsuche eines Bereichs, je Filtertyp spezialisiert.
    private struct Scan<H: SearchHooks>: BruteForceFilterWork {
        let lowerBound: Edge
        let upperBound: Edge
        let largestEdges: ClosedRange<Edge>?
        let hooks: H

        func run<F: BruteForceFilter>(_ filter: F.Type) throws -> [Brick] {
            try scan(from: lowerBound, to: upperBound, largestEdges: largestEdges, hooks: hooks, filter: filter)
        }
    }

    /// Prüft Kantenkombinationen mit dem Filter als Typ `F`.
    private static func scan<H: SearchHooks, F: BruteForceFilter>(
        from lowerBound: Edge,
        to upperBound: Edge,
        largestEdges: ClosedRange<Edge>?,
        hooks: H,
        filter: F.Type
    ) throws -> [Brick] {
		guard lowerBound > 0, lowerBound < upperBound, upperBound <= EulerCore.maximumEdge,
              upperBound - lowerBound >= 2 else { return [] }

		var bricks: [Brick] = []

        let first = max(lowerBound + 2, largestEdges?.lowerBound ?? lowerBound)
        let last = min(upperBound, largestEdges?.upperBound ?? upperBound)
        guard first <= last else { return [] }
        for a in first...last {
            try hooks.step(a - first, of: last - first + 1)
			let aSide = Side(a)
            let aSquare = aSide.square
			let bRange = lowerBound..<a
			let bStep = F.Parity.skipsOddPairs && a.isOdd ? 2 : 1
			let bStart =
				bStep == 2
				? firstEven(in: bRange)
				: bRange.lowerBound

			guard let bStart else { continue }

			for b in stride(from: bStart, to: bRange.upperBound, by: bStep) {
				let bSide = Side(b)
                let bSquare = bSide.square
				guard hasPerfectFaceDiagonal(aSquare, bSquare, filter: F.self, hooks: hooks) else { continue }

				let cRange = lowerBound..<b
				let requiresEvenC =
					F.Parity.skipsOddPairs && (a.isOdd || b.isOdd)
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
					guard hasPerfectFaceDiagonal(aSquare, cSquare, filter: F.self, hooks: hooks) else {
						continue
					}
					guard hasPerfectFaceDiagonal(bSquare, cSquare, filter: F.self, hooks: hooks) else {
						continue
					}

					bricks.append(Brick(uncheckedA: aSide.value, b: bSide.value, c: cSide.value))
				}
			}
		}

		_ = hooks.finish(count: 0)
		return bricks
	}

    /// Bereitet die Bereichsfunktion für den Suchlauf vor; ohne Tripelzählung.
    /// - Parameters:
    ///   - configuration: Globale Suchkonfiguration mit Filtern.
    ///   - addOns: Add-on-Einstellungen; ausgeschaltet läuft die Grundfunktion.
    /// - Returns: Bereichsfunktion für die direkte Kantenprüfung.
    /// - Throws: `CancellationError` bei Task-Abbruch.
    static func prepare(_ configuration: BrickSearchConfiguration, addOns: BrickSearchAddOns = .init()) throws -> RangeWorker {
        try Task.checkCancellation()
        let lower = configuration.edges.lowerBound, upper = configuration.edges.upperBound
        guard addOns.enabled else {
            return { range in
                RangeResult(largestEdgeRange: range, bricks: try scan(from: lower, to: upper, options: configuration.options, largestEdges: range, hooks: NoHooks()))
            }
        }
        guard addOns.filterStatistics else {
            return { range in
                RangeResult(largestEdgeRange: range, bricks: try scan(from: lower, to: upper, options: configuration.options, largestEdges: range, hooks: RuntimeHooks(addOns, range: range)))
            }
        }
        return { range in
            let hooks = FilterCountingHooks(RuntimeHooks(addOns, range: range))
            let bricks = try scan(from: lower, to: upper, options: configuration.options, largestEdges: range, hooks: hooks)
            return RangeResult(largestEdgeRange: range, bricks: bricks, filterStatistics: hooks.filterStatistics)
        }
    }

	private static func firstEven(in range: Range<Edge>) -> Edge? {
		guard !range.isEmpty else { return nil }
		let first =
			range.lowerBound.isOdd ? range.lowerBound + 1 : range.lowerBound
		return first < range.upperBound ? first : nil
	}

	/// Prüft eine Flächendiagonale; die Hooks beobachten Residuenfilter und Quadratprüfung.
	private static func hasPerfectFaceDiagonal<H: SearchHooks, F: BruteForceFilter>(_ lhsSquare: SquareSum, _ rhsSquare: SquareSum, filter: F.Type, hooks: H)
		-> Bool
	{
		let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
		guard !sumOverflow else { return false }
		hooks.countFilter(.candidate)
		guard F.Residue.allows(sum) else { hooks.countFilter(.residueRejected); return false }
		hooks.countFilter(.squareCheck)
		guard perfectSquareRoot(sum) != nil else { return false }
		hooks.countFilter(.hit)
		return true
	}
}

extension Int {
	fileprivate var isOdd: Bool { self & 1 == 1 }
}
