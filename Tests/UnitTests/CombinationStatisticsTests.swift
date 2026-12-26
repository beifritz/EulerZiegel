import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Gewichtete Filterstatistik")
struct CombinationStatisticsTests {
    /// Alle Brute-Force-Filterkombinationen aus Unterkante, Parität und Residuen.
    private static let bruteForceOptions: [EulerCore.Options] = ["off", "on"].flatMap { bound in
        ["off", "on"].flatMap { parity in
            ["off", "on"].map { residues in EulerCore.Options(["lowerBound": bound, "parity": parity, "residues": residues]) }
        }
    }

    /// Statistik und Ziegel eines Laufs über alle Bereiche.
    private func run(_ path: EulerCore.Path, options: EulerCore.Options, minEdge: Edge, upper: Edge)
        async throws -> (statistics: EulerCore.FilterStatistics, bricks: Int) {
        let configuration = try EulerCore.Configuration(from: minEdge, to: upper, algorithm: path.algorithm, mode: path.mode,
                                                         options: options, workers: 2, rangeSize: 37)
        var total = EulerCore.FilterStatistics()
        var bricks = 0
        for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, filterStatistics: true)) {
            total = total + (batch.filterStatistics ?? .init())
            bricks += batch.bricks.count
        }
        return (total, bricks)
    }

    /// Prüft die Abschnitte eines Laufs gegen alle Kantenkombinationen im Bereich.
    /// - Returns: Abschnitte des Laufs.
    @discardableResult
    private func check(_ path: EulerCore.Path, options: EulerCore.Options, minEdge: Edge, upper: Edge) async throws
        -> [FilterStatisticsText.CombinationSegment] {
        let (statistics, bricks) = try await run(path, options: options, minEdge: minEdge, upper: upper)
        let combinations = FilterStatisticsText.combinations(in: minEdge...upper, minimum: minEdge)
        let segments = FilterStatisticsText.combinationSegments(statistics, combinations: combinations)
        let counted = segments.filter { $0.kind != .untouched }.reduce(0) { $0 + $1.value }
        let context = "\(path.id) \(options) ab \(minEdge)"
        #expect(counted <= combinations, "\(context): \(counted) > \(combinations)")
        #expect(segments.allSatisfy { $0.value == $0.value.rounded() && $0.value > 0 }, "\(context)")
        #expect(segments.reduce(0) { $0 + $1.value } == combinations, "\(context)")
        #expect(segments.first { $0.kind == .brick }?.value ?? 0 == Double(bricks), "\(context)")
        return segments
    }

    @Test("Brute Force direkt verteilt jede Kantenkombination genau einmal",
          arguments: bruteForceOptions, [1, 10])
    func bruteForceDirect(options: EulerCore.Options, minEdge: Edge) async throws {
        let path = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .direct))
        let segments = try await check(path, options: options, minEdge: minEdge, upper: 300)
        #expect(!segments.contains { $0.kind == .untouched }, "\(options) ab \(minEdge)")
        #expect(segments.contains { $0.kind == .brick })
    }

    @Test("Brute Force SidePairs überschreitet die Kantenkombinationen nicht", arguments: bruteForceOptions, [1, 10])
    func bruteForceSidePairs(options: EulerCore.Options, minEdge: Edge) async throws {
        let path = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .sidePairs))
        try await check(path, options: options, minEdge: minEdge, upper: 300)
    }

    @Test("Euklid und Gauß überschreiten die Kantenkombinationen nicht",
          arguments: EulerCore.Path.all.filter { $0.algorithm != .bruteForce && $0.addOns.contains(.filterStatistics) }, [1, 10])
    func tablePaths(path: EulerCore.Path, minEdge: Edge) async throws {
        let segments = try await check(path, options: [:], minEdge: minEdge, upper: 300)
        #expect(segments.contains { $0.kind == .primitive })
    }

    @Test("Abschnitte folgen fester Reihenfolge und lassen Nullen weg")
    func segmentOrder() {
        var statistics = EulerCore.FilterStatistics()
        statistics.parityCombinations = 30
        statistics.pairChecks = 12
        statistics.pairHits = 2
        statistics.nonPrimitiveHits = 1
        let segments = FilterStatisticsText.combinationSegments(statistics, combinations: 100)
        #expect(segments.map(\.kind) == [.parity, .pairCheck, .nonPrimitive, .brick, .untouched])
        #expect(segments.map(\.value) == [30, 9, 1, 2, 58])
        #expect(segments.first?.share == 0.3)
        #expect(FilterStatisticsText.combinationSegments(statistics, combinations: 0).isEmpty)
    }

    @Test("Rundungsreste großer Summen gelten nicht als unangefasst")
    func roundingRest() {
        var statistics = EulerCore.FilterStatistics()
        statistics.squareCombinations = 1e17
        #expect(FilterStatisticsText.combinationSegments(statistics, combinations: 1e17 + 16).map(\.kind) == [.square])
        #expect(FilterStatisticsText.combinationSegments(statistics, combinations: 1.01e17).last?.kind == .untouched)
    }

    @Test("Anteile behalten drei gültige Stellen und eine feste Breite")
    func shareText() {
        // Prozentformat und Zehnerpotenz trennen „%“ mit einem geschützten Leerzeichen.
        let texts = [0.25, 0.000251, 0.0000124, 2.41e-15, 9.999e-10, 0].map { FilterStatisticsText.combinationShareText($0).replacingOccurrences(of: "\u{00A0}", with: " ") }
        #expect(texts == ["25,0 %", "0,0251 %", "1,24 · 10⁻³ %", "2,41 · 10⁻¹³ %", "1,00 · 10⁻⁷ %", "0 %"])
    }
}
