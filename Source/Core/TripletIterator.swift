//
//  TripletIterator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 20.09.25.
//

import Foundation
import Playgrounds

// MARK: - Private Extensions

fileprivate extension Bool {
	/// Konvertiert einen Bool-Wert zu einem BinaryInteger-Typ
	/// - Returns: 1 für true, 0 für false
	func toInt<T>() -> T where T: BinaryInteger {
		T(self ? 1 : 0)
	}
}

fileprivate extension BinaryInteger {
	/// Überprüft ob eine Zahl ungerade ist
	var isOdd: Bool { 
		(self & 1) == 1 
	}
}

// MARK: - TripletIterator

/// Iterator für die Generierung pythagoräischer Tripel
///
/// Dieser Iterator unterstützt verschiedene mathematische Algorithmen zur
/// systematischen Erzeugung pythagoräischer Tripel (u, v, w) mit u² + v² = w².
///
/// **Unterstützte Algorithmen:**
/// - `.euclidean`: Euklids klassische Formel mit Parametern m, n
/// - `.alternative`: Alternative Parametrisierung mit Parametern i, j
///
/// **Beispiel:**
/// ```swift
/// let iterator = TripletIterator(start: 1, end: 100, alg: .euclidean)
/// for (u, v, w) in iterator {
///     print("(\(u), \(v), \(w)): \(u*u + v*v) = \(w*w)")
/// }
/// ```
struct TripletIterator: Sequence, IteratorProtocol {

	// MARK: - Algorithm Enum
	
	/// Algorithmus zur Generierung pythagoräischer Tripel
	enum Algorithmus: String, CaseIterable, CustomStringConvertible {
		/// Euklids klassische Formel mit m,n Parametern (bevorzugt)
		case euclidean = "mn"
		case alternative = "ij"
		
		/// Startwert für den kleineren Parameter
		var parameterStart: Int { 
			switch self {
			case .euclidean: return 1
			case .alternative: return 1
			}
		}
		
		/// Minimaler Startwert für den größeren Parameter
		var minimumStart: Int { 
			switch self {
			case .euclidean: return 2
			case .alternative: return 1
			}
		}
		
		/// Divisor für die Bereichsberechnung
		var scalingDivisor: Int { 
			switch self {
			case .euclidean: return 4
			case .alternative: return 8
			}
		}
		
		/// Beschreibende Namen für die Parameter
		var parameterNames: (larger: String, smaller: String) { 
			switch self {
			case .euclidean: return ("m", "n")
			case .alternative: return ("i", "j")
			}
		}
		
		/// Beschreibung des Algorithmus
		var description: String { 
			switch self {
			case .euclidean: return "Euklids Formel (m,n)"
			case .alternative: return "Alternative Parametrisierung (i,j)"
			}
		}
		
		/// Mathematische Formel als String
		var formula: String { 
			switch self {
			case .euclidean: return "u=m²-n², v=2mn, w=m²+n²"
			case .alternative: return "experimentell: abgebildet auf (m,n)"
			}
		}
		
		/// Validiert ob die Parameter für diesen Algorithmus geeignet sind
		/// - Parameters:
		///   - larger: Größerer Parameter
		///   - smaller: Kleinerer Parameter
		/// - Returns: true wenn die Parameter für den Algorithmus gültig sind
		func validateParameters(larger: Int, smaller: Int) -> Bool {
			guard larger > 0 && smaller >= 0 else { return false }
			return larger > smaller && smaller >= parameterStart && larger >= minimumStart
		}
	}
	
	// MARK: - Properties

	/// Aktuelle Position im Parameter-Raum
	private var current: ParameterPosition
	/// End-Position für die Iteration
	private let end: ParameterPosition
	/// Schrittweite für die Parameter-Iteration
	private let delta: Int
	/// Verwendeter Algorithmus
	private let alg: Algorithmus
	
	// MARK: - ParameterPosition
	
	/// Repräsentiert eine Position im Parameter-Raum für die Tripel-Generation
	/// 
	/// Diese Struktur kapselt die mathematische Abbildung zwischen linearen Indizes
	/// und zwei-dimensionalen Parameter-Paaren (m,n) bzw. (i,j) für verschiedene
	/// Algorithmen zur Generierung pythagoräischer Tripel.
	private struct ParameterPosition: Comparable {
		/// Größerer Parameter (m in Euklids Formel, i in alternativer Parametrisierung)
		var majorParameter: Int
		
		/// Kleinerer Parameter (n in Euklids Formel, j in alternativer Parametrisierung)  
		var minorParameter: Int
		
		/// Flacher linearer Index für effiziente Vergleiche und Iteration
		private(set) var flattenedIndex: Int
		
		// MARK: - Computed Properties für Kompatibilität
		
		/// Alias für majorParameter (zur Kompatibilität mit bestehender Implementierung)
		var m: Int {
			get { majorParameter }
			set { 
				majorParameter = newValue
				updateFlattenedIndex()
			}
		}
		
		/// Alias für minorParameter (zur Kompatibilität mit bestehender Implementierung)
		var n: Int {
			get { minorParameter }
			set { 
				minorParameter = newValue
				updateFlattenedIndex()
			}
		}
		
		/// Alias für flattenedIndex (zur Kompatibilität mit bestehender Implementierung)
		var fln: Int { 
			flattenedIndex 
		}
		
		// MARK: - Initializers
		
		/// Initialisiert Position mit expliziten Parametern
		/// - Parameters:
		///   - major: Größerer Parameter (m oder i)
		///   - minor: Kleinerer Parameter (n oder j)
		/// - Precondition: major > minor ≥ 0 und major > 0
		init(major: Int, minor: Int) {
			precondition(major > 0, "Größerer Parameter muss positiv sein")
			precondition(minor >= 0, "Kleinerer Parameter muss nicht-negativ sein")
			precondition(major > minor, "Größerer Parameter muss größer als kleinerer sein")
			
			self.majorParameter = major
			self.minorParameter = minor
			self.flattenedIndex = Self.calculateFlattenedIndex(major: major, minor: minor)
		}
		
		/// Kompatibilitäts-Initializer für bestehende m,n Notation
		init(m: Int, n: Int) {
			self.init(major: m, minor: n)
		}
		
		/// Initialisiert Position aus flachem Index
		/// - Parameter flatIndex: Linearer Index zur Rückkonvertierung in Parameter-Paar
		init(fromFlattenedIndex flatIndex: Int) {
			let (major, minor) = Self.parametersFromFlattenedIndex(flatIndex)
			self.init(major: major, minor: minor)
		}
		
		/// Kompatibilitäts-Initializer für bestehende Implementierung
		init(_ flatIndex: Int) {
			self.init(fromFlattenedIndex: flatIndex)
		}
		
		// MARK: - Mutation Methods
		
		/// Inkrementiert die Position zum nächsten gültigen Parameter-Paar
		/// 
		/// Diese Methode implementiert die Iteration durch den zwei-dimensionalen
		/// Parameter-Raum in einer systematischen Weise, die alle gültigen
		/// Kombinationen abdeckt.
		/// 
		/// - Parameters:
		///   - majorDelta: Schrittweite für den größeren Parameter
		///   - minorStart: Startwert für den kleineren Parameter bei Überlauf
		/// - Precondition: majorDelta > 0 und minorStart ≥ 0
		mutating func advance(majorDelta: Int, minorStart: Int) {
			precondition(majorDelta > 0, "Major-Delta muss positiv sein")
			precondition(minorStart >= 0, "Minor-Start muss nicht-negativ sein")
			
			minorParameter += 1
			
			// Überlauf: nächste "Reihe" in der Parameter-Matrix
			if majorParameter <= minorParameter {
				majorParameter += majorDelta
				minorParameter = minorStart
			}
			
			updateFlattenedIndex()
		}
		
		/// Kompatibilitätsmethode für bestehende Implementierung
		mutating func inc(_ majorDelta: Int, _ minorStart: Int) {
			advance(majorDelta: majorDelta, minorStart: minorStart)
		}
		
		// MARK: - Private Helper Methods
		
		/// Aktualisiert den flachen Index basierend auf aktuellen Parametern
		private mutating func updateFlattenedIndex() {
			flattenedIndex = Self.calculateFlattenedIndex(major: majorParameter, minor: minorParameter)
		}
		
		/// Berechnet flachen Index aus Parameter-Paar
		/// 
		/// Verwendet die Triangular-Number-Formula: T(m) = m*(m-1)/2
		/// Der resultierende Index ermöglicht eine eindeutige lineare Abbildung
		/// der zwei-dimensionalen Parameter-Paare (major, minor) mit major > minor ≥ 0.
		/// 
		/// Für Parameter-Paar (major, minor) ist der Index:
		/// - Anzahl aller Paare (m,n) mit m < major: T(major) = major*(major-1)/2
		/// - Plus Offset durch minor: minor
		/// 
		/// - Parameters:
		///   - major: Größerer Parameter
		///   - minor: Kleinerer Parameter  
		/// - Returns: Flacher linearer Index
		private static func calculateFlattenedIndex(major: Int, minor: Int) -> Int {
			// Triangularzahl T(major) = major*(major-1)/2 plus minor als Offset
			return major * (major - 1) / 2 + minor
		}
		
		/// Rekonstruiert Parameter-Paar aus flachem Index
		/// 
		/// Invertiert die Triangular-Number-Berechnung mittels Quadratwurzel.
		/// Die mathematische Umkehrung der Formel T(m) = m*(m-1)/2 ergibt:
		/// m = (1 + √(1 + 8*flatIndex)) / 2
		/// 
		/// Dann wird der Minor-Parameter als flatIndex - T(major) berechnet,
		/// wobei T(major) = major*(major-1)/2 ist.
		/// 
		/// - Parameter flatIndex: Zu konvertierender linearer Index
		/// - Returns: Tupel mit (major, minor) Parametern
		private static func parametersFromFlattenedIndex(_ flatIndex: Int) -> (major: Int, minor: Int) {
			let doubleIndex = Double(flatIndex)
			
			// Korrekte Inverse der Triangularzahl-Formel: m = (1 + √(1 + 8*i)) / 2
			let majorDouble = (1 + (1 + 8 * doubleIndex).squareRoot()) / 2
			let major = Int(majorDouble.rounded(.down))
			
			// Minor-Parameter: flatIndex - T(major) = flatIndex - major*(major-1)/2
			let triangularMajor = major * (major - 1) / 2
			let minor = flatIndex - triangularMajor
			
			return (major: major, minor: minor)
		}
		
		// MARK: - Comparable Conformance
		
		static func < (lhs: ParameterPosition, rhs: ParameterPosition) -> Bool {
			lhs.flattenedIndex < rhs.flattenedIndex
		}
		
		static func == (lhs: ParameterPosition, rhs: ParameterPosition) -> Bool {
			lhs.flattenedIndex == rhs.flattenedIndex
		}
	}
	
	// MARK: - Initializers
	
	/// Initialisiert einen TripletIterator
	/// 
	/// - Parameters:
	///   - s: Startwert für die Tripel-Generierung (wird durch scalingDivisor geteilt)
	///   - e: Endwert für die Tripel-Generierung (wird durch scalingDivisor geteilt)  
	///   - delta: Schrittweite für die Parameter-Iteration (default: 1)
	///   - alg: Zu verwendender Algorithmus (default: .euclidean)
	/// - Precondition: s > 0, e ≥ s, delta > 0
	init(
		start s: Int = 1,
		end e: Int,
		delta: Int = 1,
		alg: Algorithmus = .euclidean
	) {
		precondition(s > 0, "Startwert muss positiv sein")
		precondition(e >= s, "Endwert muss >= Startwert sein")
		precondition(delta > 0, "Delta muss positiv sein")

		// Berechnung der Startwerte basierend auf dem gewählten Algorithmus
		let start = Swift.max(s / alg.scalingDivisor, alg.minimumStart)
		let end = Swift.max(e / alg.scalingDivisor, alg.minimumStart)

		self.alg = alg
		self.end = ParameterPosition(fromFlattenedIndex: end)
		self.current = ParameterPosition(fromFlattenedIndex: start)
		self.delta = delta
	}
	
	// MARK: - Private Algorithm Methods

	/// Berechnet das nächste pythagoräische Tripel mit Euklid's Formel
	/// 
	/// Verwendet die klassische euklidische Methode zur Generierung
	/// pythagoräischer Tripel mit den Formeln:
	/// - u = m² - n² (Differenz der Quadrate)
	/// - v = 2mn (Doppeltes Produkt)
	/// - w = m² + n² (Summe der Quadrate)
	/// 
	/// - Returns: Ein Tripel (u, v, w) wobei u² + v² = w²
	private func algorithm() -> (u: Int, v: Int, w: Int) {
		let pair = (current.m, current.n)
		switch alg {
		case .euclidean:
			return euclideanFormula(m: pair.0, n: pair.1)
		case .alternative:
			// Vorläufige Abbildung auf Euklid, damit die Pipeline funktioniert
			return euclideanFormula(m: pair.0, n: pair.1)
		}
	}
	
	/// Euklids Formel für pythagoräische Tripel
	/// 
	/// Implementiert die klassische euklidische Methode zur Generierung
	/// pythagoräischer Tripel mit den Formeln:
	/// - u = m² - n² (Differenz der Quadrate)
	/// - v = 2mn (Doppeltes Produkt)
	/// - w = m² + n² (Summe der Quadrate)
	/// 
	/// - Parameters:
	///   - m: Größerer Parameter (m > n)
	///   - n: Kleinerer Parameter
	/// - Returns: Pythagoräisches Tripel (u, v, w)
	private func euclideanFormula(m: Int, n: Int) -> (u: Int, v: Int, w: Int) {
		let mSquared = m * m
		let nSquared = n * n
		let twoMN = 2 * m * n
		
		let u = mSquared - nSquared  // Differenz der Quadrate
		let v = twoMN               // Doppeltes Produkt
		let w = mSquared + nSquared  // Summe der Quadrate
		
		return (u, v, w)
	}
	

	// MARK: - Validation and Normalization
	
	/// Überprüft ob ein Tripel tatsächlich pythagoräisch ist
	/// 
	/// Validiert die pythagoräische Eigenschaft: u² + v² = w²
	/// Diese Methode wird hauptsächlich für Debug-Zwecke verwendet.
	/// 
	/// - Parameter triplet: Das zu prüfende Tripel (u, v, w)
	/// - Returns: true wenn u² + v² = w²
	private func validatePythagoreanTriplet(_ triplet: (u: Int, v: Int, w: Int)) -> Bool {
		let u2 = triplet.u * triplet.u
		let v2 = triplet.v * triplet.v
		let w2 = triplet.w * triplet.w
		return u2 + v2 == w2
	}
	

	/// Normalisiert ein Tripel (sortiert u und v, sodass u ≤ v)
	/// 
	/// Stellt sicher, dass das resultierende Tripel die Konvention u ≤ v ≤ w
	/// erfüllt, was die Konsistenz der Ausgabe gewährleistet.
	/// 
	/// - Parameter triplet: Das zu normalisierende Tripel
	/// - Returns: Normalisiertes Tripel mit u ≤ v ≤ w
	private func normalizeTriplet(_ triplet: (u: Int, v: Int, w: Int)) -> (u: Int, v: Int, w: Int) {
		let sortedUV = triplet.u <= triplet.v ? (triplet.u, triplet.v) : (triplet.v, triplet.u)
		return (sortedUV.0, sortedUV.1, triplet.w)
	}
	
	// MARK: - IteratorProtocol Conformance


	/// Gibt das nächste pythagoräische Tripel zurück
	/// 
	/// Diese Methode implementiert das IteratorProtocol und ermöglicht
	/// die Verwendung des TripletIterator in for-in Schleifen.
	/// 
	/// - Returns: Ein validiertes und normalisiertes Tripel, oder nil wenn das Ende erreicht ist
	mutating func next() -> (u: Int, v: Int, w: Int)? {
		defer {
			current.advance(majorDelta: delta, minorStart: alg.parameterStart)
		}

		guard current <= end else {
			return nil
		}

		let triplet = algorithm()
		
		// Debug-Validierung (kann in Produktion entfernt werden)
		#if DEBUG
		assert(validatePythagoreanTriplet(triplet), "Generiertes Tripel ist nicht pythagoräisch: \(triplet)")
		#endif
		
		return normalizeTriplet(triplet)
	}

}

// MARK: - Playground Demo

#Playground {
	print("=== Pythagoräische Tripel Generator ===\n")
	
	// Test der scalingDivisor Werte für verschiedene Bereiche
	print("🔍 Test der scalingDivisor Werte:")
	
	print("Für kleine Zahlen (start=20, end=100):")
	let euclidSmallStart = max(20 / 4, 2)
	let euclidSmallEnd = max(100 / 4, 2)
	let altSmallStart = max(20 / 8, 1)
	let altSmallEnd = max(100 / 8, 1)
	print("  Euklid: Parameter von \(euclidSmallStart) bis \(euclidSmallEnd)")
	print("  Alternative: Parameter von \(altSmallStart) bis \(altSmallEnd)")
	
	print("\nFür große Zahlen (start=10000, end=100000):")
	let euclidLargeStart = max(10000 / 4, 2)
	let euclidLargeEnd = max(100000 / 4, 2)
	let altLargeStart = max(10000 / 8, 1)
	let altLargeEnd = max(100000 / 8, 1)
	print("  Euklid: Parameter von \(euclidLargeStart) bis \(euclidLargeEnd)")
	print("  Alternative: Parameter von \(altLargeStart) bis \(altLargeEnd)\n")
	
	// Test mit kleineren Bereichen
	print("🔢 Euklid's Formel (m,n):")
	let mnTriplets = TripletIterator(start: 20, end: 100, delta: 1, alg: .euclidean)
	let mnArray = mnTriplets.map { u, v, w in Triplet(u, v, w)! }.sorted()
	for (index, triplet) in mnArray.prefix(5).enumerated() {
		print("  \(index + 1). \(triplet)")
	}
	print("  ... (\(mnArray.count) Tripel insgesamt)\n")
	
	// Test mit großen Zahlen (reduzierte Anzahl für Performance)
	print("🚀 Test mit größeren Zahlen (start=1000, end=5000):")
	let largeMN = TripletIterator(start: 1000, end: 5000, alg: .euclidean)
	
	print("Erste 3 Euklid-Tripel (große Zahlen):")
	for (i, triplet) in largeMN.prefix(3).enumerated() {
		print("  \(i+1). (\(triplet.u), \(triplet.v), \(triplet.w))")
	}

}

