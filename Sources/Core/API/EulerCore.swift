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
    case unsupportedEuclidFilters

    /// Verständliche Erklärung einer ungültigen Suchkonfiguration.
    public var errorDescription: String? {
        switch self {
        case .invalidEdgeRange: "Kanten müssen zwischen 1 und \(EulerCore.maximumEdge) liegen; Ende muss mindestens Start sein."
        case .invalidParallelConfiguration: "Workerzahl und Bereichsgröße müssen größer als null sein."
        case .invalidFilters: "Gültige Filter sind parity und residues."
        case .unsupportedEuclidFilters: "Euklid unterstützt derzeit nur Filter none."
        }
    }
}

/// Die öffentliche Fassade für die Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `Search` und `Math` verborgen.
public enum EulerCore {
    /// Größte Kante, deren doppelte Quadratzahl in UInt64 darstellbar ist.
    public static let maximumEdge: Edge = CoreGlobal.maximumEdge

    /// Liefert abgeschlossene Bereiche in Abschlussreihenfolge.
    /// - Parameter configuration: Unveränderliche globale Suchkonfiguration.
    /// - Returns: Asynchrone Folge disjunkter Bereichsergebnisse.
    /// - Throws: Die Folge meldet Fehler und CancellationError bei Abbruch.
    public static func batches(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        batches(configuration, makeWorker: { try SearchDispatcher.prepare(configuration, progress: progress) }, progress: progress)
    }

    static func batches(_ configuration: BrickSearchConfiguration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        RangeExecutor.batches(configuration, makeWorker: makeWorker, progress: progress)
    }

}
