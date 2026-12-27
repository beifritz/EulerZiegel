import Foundation
import EulerZiegelCore

/// Suchraumbild „Millimeterpapier“: ein Feld je Paar (a, b), das für die Säule aller c steht.
///
/// Scheitert das Paar, trägt die ganze Säule dessen Schicksal (`CombinationFates.pairFate`); bei
/// ganzzahligem Paar entscheiden die c einzeln, das Feld zeigt dann „Paar ganzzahlig“ oder den Fund.
/// Nur gescheiterte Paare zählen ihre Säule auf einmal, sodass das Bild bis `maximumEdge` ohne
/// Suchlauf sofort entsteht. Die Zählung je Schicksal entspricht der gewichteten Filterstatistik.
struct SearchSpaceMap: Sendable {
    /// Größte Kante des Bilds; darüber zeigt es einen Ausschnitt.
    static let maximumEdge: Edge = 250

    /// Farbe eines Felds: Schicksal der Säule.
    enum Column: UInt8, CaseIterable, Sendable {
        case lowerBound, parity, residue, square, pair, nonPrimitive, brick
    }

    /// Untergrenze aller Kanten.
    let minimum: Edge
    /// Größte gezeichnete Kante a.
    let upper: Edge
    /// Ob die Obergrenze des Suchauftrags über `maximumEdge` liegt.
    let isTruncated: Bool
    /// Felder je Säulenfarbe.
    let fieldCounts: [Column: Int]
    /// Kantenkombinationen je Schicksal.
    let combinationCounts: [EulerCore.CombinationFate: Int]
    /// Felder (a, b) mit b > Untergrenze, je a aufsteigend nach b.
    private let columns: [Column]

    /// Berechnet das Bild für den Suchweg und die Filter des Suchauftrags.
    /// - Parameter configuration: Geprüfte Suchkonfiguration; Auswahl, Worker und Paketgröße zählen nicht.
    /// - Returns: nil, wenn der Suchweg das Schicksal nicht berechnen kann
    ///   (`EulerCore.Path.classifiesCombinations`).
    init?(configuration: EulerCore.Configuration) {
        let minimum = configuration.edges.lowerBound
        let upper = min(configuration.edges.upperBound, Self.maximumEdge)
        guard upper >= minimum,
              let limited = try? EulerCore.Configuration(from: minimum, to: upper, algorithm: configuration.algorithm,
                                                         mode: configuration.mode, options: configuration.options),
              let fates = EulerCore.CombinationFates(configuration: limited) else { return nil }
        self.minimum = minimum
        self.upper = upper
        isTruncated = configuration.edges.upperBound > Self.maximumEdge

        var columns: [Column] = []
        var fieldCounts: [Column: Int] = [:]
        var combinationCounts: [EulerCore.CombinationFate: Int] = [:]
        if upper >= minimum + 2 {
            columns.reserveCapacity(Self.offset(of: upper + 1, minimum: minimum))
            for a in (minimum + 2)...upper {
                for b in (minimum + 1)..<a {
                    let column: Column
                    if let fate = fates.pairFate(a: a, b: b) {
                        combinationCounts[fate, default: 0] += b - minimum
                        column = Column(fate)
                    } else {
                        var found: Column = .pair
                        for c in minimum..<b {
                            let fate = fates.fate(a: a, b: b, c: c)
                            combinationCounts[fate, default: 0] += 1
                            if fate == .brick { found = .brick } else if fate == .nonPrimitive, found == .pair { found = .nonPrimitive }
                        }
                        column = found
                    }
                    columns.append(column)
                    fieldCounts[column, default: 0] += 1
                }
            }
        }
        self.columns = columns
        self.fieldCounts = fieldCounts
        self.combinationCounts = combinationCounts
    }

    /// Farbe des Felds (a, b).
    /// - Returns: nil außerhalb von `upper` ≥ a > b > Untergrenze.
    func column(a: Edge, b: Edge) -> Column? {
        guard a <= upper, a > b, b > minimum else { return nil }
        return columns[Self.offset(of: a, minimum: minimum) + b - minimum - 1]
    }

    /// Erstes Feld der Kante a: Je a liegen a − Untergrenze − 1 Felder, beginnend bei a = Untergrenze + 2.
    private static func offset(of a: Edge, minimum: Edge) -> Int {
        let steps = a - minimum - 2
        return steps > 0 ? steps * (steps + 1) / 2 : 0
    }
}

extension SearchSpaceMap.Column {
    /// Säulenfarbe eines gescheiterten Paars.
    /// - Parameter fate: Schicksal aus `CombinationFates.pairFate`.
    init(_ fate: EulerCore.CombinationFate) {
        switch fate {
        case .lowerBound: self = .lowerBound
        case .parity: self = .parity
        case .residue: self = .residue
        case .square: self = .square
        case .nonPrimitive: self = .nonPrimitive
        case .brick: self = .brick
        }
    }

    /// Bezeichnung in Legende und Hover.
    var label: String {
        switch self {
        case .lowerBound: String(localized: "Unterkante")
        case .parity: String(localized: "Parität")
        case .residue: String(localized: "Residuen")
        case .square: String(localized: "Quadratprüfung")
        case .pair: String(localized: "Paar ganzzahlig")
        case .nonPrimitive: String(localized: "ggT > 1 verworfen")
        case .brick: String(localized: "Ziegel")
        }
    }
}
