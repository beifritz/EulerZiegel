/// Kanonisches Kathetenpaar eines pythagoräischen Tripels.
///
/// Die Katheten müssen positiv sein; die pythagoräische Gleichung wird nicht geprüft.
struct LegPair: Hashable, Sendable {
    /// Größere Kathete.
    let high: Edge
    /// Kleinere Kathete.
    let low: Edge

    /// Ordnet zwei Katheten unabhängig von ihrer Eingabereihenfolge.
    /// - Parameters:
    ///   - high: Eine Kathete.
    ///   - low: Die andere Kathete.
    /// - Precondition: Beide Katheten sind positiv.
    init(high: Edge, low: Edge) {
        precondition(high > 0 && low > 0)
        self.high = max(high, low)
        self.low = min(high, low)
    }

    /// Summe der Kathetenquadrate; die Summe muss in UInt64 darstellbar sein.
    var sumOfSquares: SquareSum {
		let high = SquareSum(high)
		let low = SquareSum(low)
		return high * high + low * low
	}
}
