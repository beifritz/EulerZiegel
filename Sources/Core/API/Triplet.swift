/// Ein pythagoräisches Tripel mit absteigend geordneten Katheten.
public struct Triplet: Hashable, Sendable {
    /// Größere Kathete.
    public let high: Edge
    /// Kleinere Kathete.
    public let low: Edge
    /// Ganzzahlige Hypotenuse.
    public let hypotenuse: Edge

    /// Prüft zwei Katheten und berechnet ihre ganzzahlige Hypotenuse.
    /// - Parameters:
    ///   - first: Erste positive Kathete, höchstens `EulerCore.maximumEdge`.
    ///   - second: Zweite positive Kathete, höchstens `EulerCore.maximumEdge`.
    /// - Returns: Ein Tripel bei ganzzahliger Hypotenuse, andernfalls `nil`.
    public init?(_ first: Edge, _ second: Edge) {
        guard first > 0, second > 0,
              first <= EulerCore.maximumEdge, second <= EulerCore.maximumEdge,
              let hypotenuse = Side(first).perfectFaceDiagonal(with: Side(second)) else { return nil }
        self.high = max(first, second)
        self.low = min(first, second)
        self.hypotenuse = hypotenuse
    }
}
