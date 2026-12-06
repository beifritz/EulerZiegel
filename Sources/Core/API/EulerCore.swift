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
    /// Die globalen Kantengrenzen sind ungültig.
    case invalidEdgeRange
    /// Workerzahl oder Bereichsgröße ist nicht positiv.
    case invalidParallelConfiguration
    /// Die Filtermenge enthält unbekannte Optionen.
    case invalidFilters
    /// Für Euklid wurde ein derzeit nicht unterstützter Filter gewählt.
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
    /// - Parameters:
    ///   - configuration: Unveränderliche globale Suchkonfiguration.
    ///   - progress: Optionaler Arbeitsstand für diesen Suchlauf.
    /// - Returns: Asynchrone Folge disjunkter Bereichsergebnisse; sie meldet
    ///   Fehler und `CancellationError` bei Abbruch während der Iteration.
    public static func batches(_ configuration: BrickSearchConfiguration, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        batches(configuration, makeWorker: { try SearchDispatcher.prepare(configuration, progress: progress) }, progress: progress)
    }

    static func batches(_ configuration: BrickSearchConfiguration, makeWorker: @escaping @Sendable () throws -> RangeWorker, progress: BrickSearchProgress? = nil) -> AsyncThrowingStream<BrickSearchBatch, any Error> {
        RangeExecutor.batches(configuration, makeWorker: makeWorker, progress: progress)
    }

}
