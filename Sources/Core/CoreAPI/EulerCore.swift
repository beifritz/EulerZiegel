//
//  EulerCore.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  CoreAPI
//
//  Öffentliche Fassade des Core-Moduls.
//

import Foundation
import MathCore

/// Konfigurationsfehler der asynchronen Suche; Abbruch wirft separat CancellationError.
public enum BrickSearchError: Error, Equatable, Sendable {
    case invalidEdgeRange
    case invalidParallelConfiguration
}

/// Bereichsgröße und maximale Workerzahl der asynchronen MathCore-Suche.
public struct BrickScanParallelConfiguration: Sendable {
    /// Anzahl größter Kanten pro Arbeitsbereich.
    public let rangeSize: Int
    /// Maximale Anzahl gleichzeitig berechneter Bereiche.
    public let maximumConcurrentTasks: Int

    /// Erstellt eine geprüfte Bereichskonfiguration.
    /// - Parameters:
    ///   - rangeSize: Positive Bereichsgröße.
    ///   - maximumConcurrentTasks: Positive Workerzahl; 1 verarbeitet Bereiche direkt.
    /// - Throws: BrickSearchError.invalidParallelConfiguration bei nicht positiven Werten.
    public init(rangeSize: Int, maximumConcurrentTasks: Int) throws {
        guard rangeSize > 0, maximumConcurrentTasks > 0 else {
            throw BrickSearchError.invalidParallelConfiguration
        }
        self.rangeSize = rangeSize
        self.maximumConcurrentTasks = maximumConcurrentTasks
    }
}

/// Steuert, ob die Brute-Force-Suche unmögliche Paritätskombinationen überspringt.
public enum BruteForceParityStrategy: Sendable {
	/// Prüft jede kanonische Kombination mit Schrittweite 1.
	case none

	/// Erzeugt nur Kombinationen mit höchstens einer ungeraden Kante.
	///
	/// Zwei ungerade Kanten können keine ganzzahlige Flächendiagonale besitzen,
	/// weil die Summe ihrer Quadrate kongruent zu 2 modulo 4 ist.
	case oddStride
}

/// Wählt das Verfahren für die Euler-Ziegel-Suche.
public enum BrickSearchStrategy: Sendable {
	/// Erzeugt und kombiniert primitive sowie skalierte euklidische Tripel.
	case euclid

	/// Prüft Kantenkombinationen direkt und verwendet optional Paritätsschritte.
	/// - Parameter parity: Strategie zur Einschränkung der durchlaufenen Paritäten.
	case bruteForce(parity: BruteForceParityStrategy)
}

/// Ziegel und die während desselben Suchlaufs erfasste Tripelanzahl.
public struct BrickScanResult: Sendable {
    /// Kanonisch sortierte Euler-Ziegel ohne Duplikate.
    public let bricks: [Brick]

    /// Anzahl erzeugter Tripel einschließlich Skalierungen mit beiden Katheten im Suchbereich.
    /// Die Hypotenuse ist nicht durch den Kantenbereich begrenzt.
    /// Bei Brute Force `nil`, da dieses Verfahren keine Tripelliste erzeugt.
    public let tripletCount: Int?
}

/// Die öffentliche Fassade für Tripel-Erzeugung und Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `CoreImpl` verborgen.
public enum EulerCore {
    /// Maximale Kante der asynchronen MathCore-Suche (Flächendiagonalen in Int64).
    public static let maximumEdge = MathCore.SearchConfiguration.maximumEdge

    /// Sucht über MathCore und sammelt alle Ziegel einschließlich Skalierungen.
    ///
    /// Der globale Bereich gilt für alle drei Kanten. Bei Brute Force erzeugt
    /// MathCore Seitenpaare; oddStride wird auf den ergebnisgleichen Paritätsfilter
    /// abgebildet. Die synchrone Referenz und ihre Counts bleiben separat verfügbar.
    /// - Parameters:
    ///   - start: Kleinste Kante, mindestens 1.
    ///   - end: Größte Kante, höchstens maximumEdge und mindestens start.
    ///   - strategy: MN über euclid oder Brute-Force-Seitenpaare.
    ///   - parallel: Optional begrenzte Bereichsverarbeitung; nil sucht seriell.
    /// - Returns: Nach a, b, c aufsteigend sortierte Ziegel; alle liegen im Speicher.
    /// - Throws: BrickSearchError bei ungültigen Grenzen oder CancellationError bei Abbruch.
    public static func runScanAsync(
        from start: Int,
        to end: Int,
        strategy: BrickSearchStrategy = .euclid,
        parallel: BrickScanParallelConfiguration? = nil
    ) async throws -> [Brick] {
        try await runScanWithCountsAsync(from: start, to: end, strategy: strategy, parallel: parallel).bricks
    }

    /// Sucht über MathCore und zählt die verwendbaren Tripel im selben Lauf.
    /// - Parameters:
    ///   - start: Kleinste eingeschlossene Kante, mindestens 1.
    ///   - end: Größte eingeschlossene Kante, höchstens maximumEdge.
    ///   - strategy: MN oder Brute-Force-Seitenpaare.
    ///   - parallel: Optionale Bereichsverarbeitung; nil sucht seriell.
    /// - Returns: Sortierte Ziegel; Tripelanzahl bei Euklid, bei Brute Force nil.
    /// - Throws: BrickSearchError bei ungültigen Grenzen, CancellationError bei Abbruch.
    public static func runScanWithCountsAsync(
        from start: Int, to end: Int,
        strategy: BrickSearchStrategy = .euclid,
        parallel: BrickScanParallelConfiguration? = nil
    ) async throws -> BrickScanResult {
        try Task.checkCancellation()
        // Vor dem Erzeugen des ClosedRange prüfen, damit umgekehrte Grenzen nicht trapen.
        guard start >= 1, end >= start, end <= maximumEdge else {
            throw BrickSearchError.invalidEdgeRange
        }
        let method: MathCore.SidePairMethod
        let filters: MathCore.BruteForceFilters
        switch strategy {
        case .euclid:
            method = .mn
            filters = []
        case .bruteForce(let parity):
            method = .bruteForce
            switch parity {
            case .none: filters = []
            case .oddStride: filters = .parity
            }
        }
        let configuration = try MathCore.SearchConfiguration(
            edges: start...end, method: method, bruteForceFilters: filters
        )
        let result: MathCore.SearchResult
        if let parallel {
            let options = try MathCore.ParallelConfiguration(
                rangeSize: parallel.rangeSize,
                maximumConcurrentTasks: parallel.maximumConcurrentTasks
            )
            result = try await MathCore.searchParallelWithCounts(configuration, parallel: options)
        } else {
            result = try await MathCore.searchWithCounts(configuration)
        }
        var bricks: [Brick] = []
        bricks.reserveCapacity(result.bricks.count)
        for (index, result) in result.bricks.enumerated() {
            if index & 255 == 0 { try Task.checkCancellation() }
            bricks.append(Brick(a: result.a, b: result.b, c: result.c))
        }
        try Task.checkCancellation()
        let count: Int?
        switch strategy {
        case .euclid: count = result.sidePairCount
        case .bruteForce: count = nil
        }
        return BrickScanResult(bricks: bricks, tripletCount: count)
    }

	/// Erzeugt pythagoräische Tripel für den angegebenen Suchbereich.
	/// - Parameters:
	///   - start: Einschließlich Startwert für die relevante Kathete.
	///   - end: Einschließlich Endwert für die relevante Kathete.
	/// - Returns: Generierte pythagoräische Tripel.
	public static func generateTriplets(from start: Int, to end: Int)
		-> [Triplet]
	{
		EuclidBrickScanner.generateTriplets(aStart: start, aEnd: end)
	}

	/// Sucht Euler-Ziegel mit dem ausgewählten Verfahren.
	///
	/// Der Bereich gilt unabhängig von der Strategie für jede der drei Kanten.
	/// - Parameters:
	///   - start: Kleinster eingeschlossener Kantenwert.
	///   - end: Größter eingeschlossener Kantenwert.
	///   - strategy: Suchverfahren; standardmäßig `.euclid`.
	/// - Returns: Kanonische Euler-Bricks aus drei paarweise pythagoräischen Kanten.
	@discardableResult
	public static func runScan(
		from start: Int,
		to end: Int,
		strategy: BrickSearchStrategy = .euclid
	) -> [Brick] {
        runScanWithCounts(from: start, to: end, strategy: strategy).bricks
    }

    /// Sucht Ziegel und liefert die Anzahl der dabei erzeugten Tripel mit.
    /// - Parameters:
    ///   - start: Kleinster eingeschlossener Kantenwert.
    ///   - end: Größter eingeschlossener Kantenwert.
    ///   - strategy: Suchverfahren; standardmäßig `.euclid`.
    /// - Returns: Ziegel und Tripelanzahl aus demselben Lauf; bei Brute Force ist die Anzahl `nil`.
    public static func runScanWithCounts(
        from start: Int,
        to end: Int,
        strategy: BrickSearchStrategy = .euclid
    ) -> BrickScanResult {
        switch strategy {
        case .euclid:
            EuclidBrickScanner.buildBricks(aStart: start, aEnd: end)
        case .bruteForce(let parityStrategy):
            BrickScanResult(
                bricks: BruteForceBrickScanner.scan(
                    from: start,
                    to: end,
                    parityStrategy: parityStrategy
                ),
                tripletCount: nil
            )
        }
	}

	/// Sucht Euler-Ziegel durch direktes Durchlaufen aller Kantenkombinationen.
	///
	/// Anders als ``runScan(from:to:)`` erzeugt diese Referenzimplementierung
	/// keine pythagoräischen Tripel vorab. Der Bereich gilt für jede der drei
	/// Kanten und das Ergebnis ist bereits kanonisch sortiert.
	/// - Parameters:
	///   - start: Kleinster eingeschlossener Kantenwert; muss positiv sein.
	///   - end: Größter eingeschlossener Kantenwert.
	///   - parityStrategy: Optionale Schleifenverkürzung über Paritätsregeln.
	/// - Returns: Euler-Ziegel ohne Duplikate.
	public static func runBruteForceScan(
		from start: Int,
		to end: Int,
		parityStrategy: BruteForceParityStrategy = .oddStride
	) -> [Brick] {
		runScan(
			from: start,
			to: end,
			strategy: .bruteForce(parity: parityStrategy)
		)
	}

	/// Prüft, ob zwei Zahlen dieselbe Parität haben (beide gerade oder beide ungerade).
	/// - Parameters:
	///   - a: Erste Zahl.
	///   - b: Zweite Zahl.
	/// - Returns: `true`, wenn gleiche Parität, sonst `false`.
	public static func isSameParity(_ a: Int, _ b: Int) -> Bool {
		(a & 1) == (b & 1)
	}

}

// MARK: - Domain-Erweiterungen

extension Triplet {
	/// Der größte gemeinsame Teiler aller drei Seiten.
	public var scalar: Int { gcd(a, gcd(b, c)) }

	/// Gibt an, ob das Tripel primitiv ist.
	public var isPrimitive: Bool { scalar == 1 }

	/// Eine Ansicht des Tripels in seiner gespeicherten Reihenfolge.
	public var normalized: Triplet { self }
}
