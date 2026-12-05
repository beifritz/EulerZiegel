/// Ganzzahliger Kanten- oder Kathetenwert; der Alias prüft keinen Wertebereich.
public typealias Edge = Int

/// Quadrat oder Quadratsumme für Flächendiagonalen, sofern in UInt64 darstellbar.
typealias SquareSum = UInt64

/// Gemeinsame numerische Grenzen und Verträge für die interne Suche.
///
/// Die Suchkonfiguration prüft positive Kanten bis `maximumEdge`.
/// Euklid-Zwischenwerte dürfen größer sein; vor Quadrat- und Summenbildung
/// müssen die jeweiligen Aufrufer deren Darstellbarkeit gewährleisten.
enum CoreGlobal {
    /// Größte Kante, deren doppelte Quadratzahl in `SquareSum` darstellbar ist.
    static let maximumEdge: Edge = Edge(integerSquareRoot(SquareSum.max / 2))
}

/// Positive Kante oder Kathete; auch Euklid-Zwischenwerte sind möglich.
/// Die Aufrufer halten den Wertebereich ein; der Initializer prüft ihn nicht.
struct Side: Hashable, Comparable, Sendable {
    let value: Edge
    /// Quadrat; der positive Wert muss quadriert in `SquareSum` passen.
    var square: SquareSum {
        let unsigned = SquareSum(value)
        return unsigned * unsigned
    }

    /// Erstellt eine Kante ohne zusätzliche Laufzeitprüfung.
    /// - Parameter value: Positive Kantenlänge, auch oberhalb der Suchgrenze.
    init(_ value: Edge) {
        self.value = value
    }

    /// Prüft die Flächendiagonale zweier Kanten im gültigen Suchbereich.
    /// - Parameter other: Zweite Kante.
    /// - Returns: Die ganzzahlige Diagonale oder nil.
    /// - Precondition: Beide Werte liegen zwischen 1 und EulerCore.maximumEdge.
    func diagonal(to other: Side) -> Int? {
        integralDiagonal(squareSum: square + other.square)
    }

    static func < (lhs: Side, rhs: Side) -> Bool { lhs.value < rhs.value }
}
