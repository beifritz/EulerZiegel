/// Optionale Vorfilter für Brute-Force-Suchwege; Euklid verwendet derzeit keine.
public struct BrickSearchFilters: OptionSet, Sendable {
    public let rawValue: UInt8
    /// Erstellt eine Filtermenge; die Suchkonfiguration prüft unbekannte Bits.
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    /// Überspringt zwei ungerade Katheten.
    public static let parity = Self(rawValue: 1)
    /// Verwirft unmögliche Quadratreste modulo 16.
    public static let residues = Self(rawValue: 2)
}

/// Interne Prüfungen der optionalen Filter vor der exakten Quadratprüfung.
extension BrickSearchFilters {
    /// Prüft die notwendige Parität zweier Katheten.
    /// - Parameters:
    ///   - a: Erste Kathete.
    ///   - b: Zweite Kathete.
    /// - Returns: false bei aktivem Paritätsfilter und zwei ungeraden Kanten.
    func allowsParity(_ a: Edge, _ b: Edge) -> Bool {
		guard contains(.parity) else { return true }
		return a & 1 == 0 || b & 1 == 0
    }

    /// Prüft nur notwendige Quadratreste, nicht die Quadrateigenschaft selbst.
    /// - Parameter value: Nichtnegative Summe zweier Kantenquadrate.
    /// - Returns: false bei aktivem Residuenfilter und unmöglichem Rest modulo 16.
    func allowsSquareCandidate(_ value: SquareSum) -> Bool {
        guard contains(.residues) else { return true }
        let residue = value & 15
        return residue == 0 || residue == 1 || residue == 4 || residue == 9
    }
}
