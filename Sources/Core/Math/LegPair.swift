/// Kanonisches Kathetenpaar eines pythagoräischen Tripels.
///
/// Die Werte werden nicht auf Positivität oder die pythagoräische Gleichung geprüft.
struct LegPair: Hashable, Sendable {
    /// Größere Kathete.
    let high: Int
    /// Kleinere Kathete.
    let low: Int

    /// Ordnet zwei Katheten unabhängig von ihrer Eingabereihenfolge.
    /// - Parameters:
    ///   - high: Eine Kathete.
    ///   - low: Die andere Kathete.
    init(high: Int, low: Int) {
        self.high = max(high, low)
        self.low = min(high, low)
    }
}
