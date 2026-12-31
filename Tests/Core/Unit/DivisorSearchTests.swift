import Testing
@testable import EulerZiegelCore

@Suite("Teilerverfahren")
struct DivisorSearchTests {
    /// Bereiche mit Untergrenze über 1 prüfen die Mindestkante; kleine Pakete schneiden
    /// die Blöcke des Faktorsiebs und die Grenze √U zwischen den beiden Flächenschleifen.
    @Test("divisor/direct trifft gaussian/direct auch in Ausschnitten und kleinen Paketen",
          arguments: [(1, 60_000, 1, 60_000), (1, 60_000, 3, 4_099), (12_345, 87_654, 2, 9_999),
                      (500_000, 560_000, 3, 15_000), (2_000_000, 2_010_000, 1, 10_000)])
    func agreesWithGaussian(bounds: (Edge, Edge, Int, Int)) async throws {
        let (lower, upper, workers, size) = bounds
        let gaussian = try EulerCore.Configuration(from: lower, to: upper, algorithm: .gaussian, mode: .direct)
        let divisor = try EulerCore.Configuration(from: lower, to: upper, algorithm: .divisor, mode: .direct,
                                                  workers: workers, rangeSize: size)
        let expected = try await searchAll(gaussian).bricks
        let found = try await searchAll(divisor).bricks
        #expect(found == expected)
        #expect(Set(found).count == found.count)
        #expect(found.allSatisfy { $0.isPrimitive && (lower...upper).contains($0.a) })
    }
}
