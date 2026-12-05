/// Kanonisches Kathetenpaar eines pythagoräischen Tripels.
///
/// Die Katheten müssen positiv sein und dürfen oberhalb der Suchgrenze liegen.
/// Die pythagoräische Gleichung wird nicht geprüft.
struct LegPair: Hashable, Sendable {
    /// Größere Kathete.
    let high: Side
    /// Kleinere Kathete.
    let low: Side

    /// Ordnet zwei Katheten unabhängig von ihrer Eingabereihenfolge.
    /// - Parameters:
    ///   - high: Eine Kathete.
    ///   - low: Die andere Kathete.
    /// - Precondition: Beide Katheten sind positiv.
    init(high: Edge, low: Edge) {
		precondition(high > 0 && low > 0)
        self.high = Side(max(high, low))
        self.low = Side(min(high, low))
    }

    /// Summe der Kathetenquadrate; nur aufrufen, wenn die Summe in UInt64 passt.
    var sumOfSquares: SquareSum {
		high.square + low.square
	}
}
