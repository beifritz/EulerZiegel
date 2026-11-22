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

/// Konfigurationsfehler der asynchronen Suche; Abbruch wirft separat CancellationError.
public enum BrickSearchError: LocalizedError, Equatable, Sendable {
    case invalidEdgeRange
    case invalidParallelConfiguration
    case unsupportedParallelism
    case invalidFilters

    /// Verständliche Erklärung einer ungültigen Suchkonfiguration.
    public var errorDescription: String? {
        switch self {
        case .invalidEdgeRange: "Kanten müssen zwischen 1 und \(EulerCore.maximumEdge) liegen; Ende muss mindestens Start sein."
        case .invalidParallelConfiguration: "Workerzahl und Bereichsgröße müssen größer als null sein."
        case .unsupportedParallelism: "Direkte Referenzen erlauben derzeit nur einen Worker."
        case .invalidFilters: "Seitenpaarfilter sind nur für Brute Force im Modus side-pairs erlaubt."
        }
    }
}

/// Bereichsgröße und maximale Workerzahl der asynchronen Core-Suche.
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
public enum BruteForceParityStrategy: String, Codable, Sendable {
	/// Prüft jede kanonische Kombination mit Schrittweite 1.
	case none

	/// Erzeugt nur Kombinationen mit höchstens einer ungeraden Kante.
	///
	/// Zwei ungerade Kanten können keine ganzzahlige Flächendiagonale besitzen,
	/// weil die Summe ihrer Quadrate kongruent zu 2 modulo 4 ist.
	case oddStride = "odd-stride"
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
    /// Bei direkter Brute Force nil.
    /// Die explizite SidePair-API zählt auch Brute-Force-Seitenpaare.
    public let tripletCount: Int?
}

/// Die öffentliche Fassade für Tripel-Erzeugung und Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `CoreImpl` verborgen.
public enum EulerCore {
    /// Maximale Kante der asynchronen Core-Suche (Flächendiagonalen in Int64).
    public static let maximumEdge = Int(Int32.max)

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
