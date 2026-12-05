//
//  EulerCore.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  API
//
//  Öffentliche Fassade des Core-Moduls.
//

import Foundation

/// Konfigurationsfehler der asynchronen Suche; Abbruch wirft separat CancellationError.
public enum BrickSearchError: LocalizedError, Equatable, Sendable {
    case invalidEdgeRange
    case invalidParallelConfiguration
    case invalidFilters

    /// Verständliche Erklärung einer ungültigen Suchkonfiguration.
    public var errorDescription: String? {
        switch self {
        case .invalidEdgeRange: "Kanten müssen zwischen 1 und \(EulerCore.maximumEdge) liegen; Ende muss mindestens Start sein."
        case .invalidParallelConfiguration: "Workerzahl und Bereichsgröße müssen größer als null sein."
        case .invalidFilters: "Gültige Filter sind parity und residues."
        }
    }
}

/// Die öffentliche Fassade für die Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `Search` und `Math` verborgen.
public enum EulerCore {
    /// Größte Kante, deren doppelte Quadratzahl in UInt64 darstellbar ist.
    public static let maximumEdge: Edge = Edge(integerSquareRoot(SquareSum.max / 2))

    /// Liefert abgeschlossene Bereiche in Abschlussreihenfolge.
    /// - Parameter configuration: Unveränderliche globale Suchkonfiguration.
    /// - Returns: Asynchrone Folge disjunkter Bereichsergebnisse.
    /// - Throws: Die Folge meldet Fehler und CancellationError bei Abbruch.
    public static func batches(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        batches(configuration, ranges: SearchDispatcher.ranges(configuration, parallel: configuration.parallel, progress: progress), progress: progress)
    }

    static func batches(_ configuration: BrickSearchConfiguration, ranges: RangeResults, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task.detached(priority: .userInitiated) {
                do {
                    try Task.checkCancellation()
                    let worker = try ranges.makeWorker()
                    progress?.prepared()
                    try await withThrowingTaskGroup(of: RangeResult.self) { group in
                        var next = configuration.edges.lowerBound
                        let upper = configuration.edges.upperBound
                        var hasMore = true
                        func addRange() {
                            guard hasMore else { return }
                            let end = next + min(configuration.rangeSize - 1, upper - next)
                            let range = next...end
                            if end == upper { hasMore = false } else { next = end + 1 }
                            group.addTask {
                                let result = try await worker(range)
                                progress?.update(range: range, pairs: false, fraction: 1)
                                return result
                            }
                        }
                        for _ in 0..<min(configuration.workers, upper - next + 1) {
                            guard hasMore else { break }
                            addRange()
                        }
                        while let result = try await group.next() {
                            try Task.checkCancellation()
                            let count = configuration.mode == .direct && configuration.algorithm == .bruteForce
                                ? nil : result.sidePairCount
                            progress?.finished(range: result.largestEdgeRange)
                            continuation.yield(BrickSearchBatch(edges: result.largestEdgeRange, bricks: result.bricks, tripletCount: count))
                            addRange()
                        }
                    }
                    try Task.checkCancellation()
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Führt einen geprüften Suchauftrag aus und zählt Tripel im selben Lauf.
    /// - Parameter configuration: Unveränderliche globale Suchkonfiguration.
    /// - Returns: Nach a/b/c sortierte Ziegel einschließlich Skalierungen; direkte Brute Force hat keinen Tripelcount.
    /// - Throws: CancellationError bei Task-Abbruch.
    public static func search(_ configuration: BrickSearchConfiguration) async throws -> BrickSearchResult {
        try Task.checkCancellation()
        let result = try await SearchDispatcher.search(configuration, parallel: configuration.parallel)
        try Task.checkCancellation()
        return result
    }
}
