//
//  EulerCore.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//

//
//  CoreAPI
//
//  Öffentliche Fassade des Core-Moduls.
//

import Foundation

/// Konfigurationsfehler der asynchronen Suche; Abbruch wirft separat CancellationError.
public enum BrickSearchError: LocalizedError, Equatable, Sendable {
    case invalidEdgeRange
    case invalidParallelConfiguration
    case unsupportedParallelism
    case invalidFilters

    /// Verständliche Erklärung einer ungültigen Suchkonfiguration.
    public var errorDescription: String? {
        switch self {
        case .invalidEdgeRange: "Kanten müssen zwischen 1 und \(EulerCore.maximumEdge) liegen; Ende muss mindestens Start sein."
        case .invalidParallelConfiguration: "Workerzahl und Bereichsgröße müssen größer als null sein."
        case .unsupportedParallelism: "Direkte Referenzen erlauben derzeit nur einen Worker."
        case .invalidFilters: "Filter sind für Brute Force und MN-Seitenpaare erlaubt; gültig sind parity und residues."
        }
    }
}

/// Ziegel und die während desselben Suchlaufs erfasste Tripelanzahl.
public struct BrickScanResult: Sendable {
    /// Kanonisch sortierte Euler-Ziegel ohne Duplikate.
    public let bricks: [Brick]

    /// Anzahl erzeugter Tripel einschließlich Skalierungen mit beiden Katheten im Suchbereich.
    /// Die Hypotenuse ist nicht durch den Kantenbereich begrenzt.
    /// Bei direkter Brute Force nil.
    /// Im SidePairs-Modus werden auch Brute-Force-Seitenpaare gezählt.
    public let tripletCount: Int?
}

/// Die öffentliche Fassade für die Euler-Ziegel-Suche.
///
/// Implementierungsdetails bleiben im internen Bereich `CoreImpl` verborgen.
public enum EulerCore {
    /// Maximale Kante der asynchronen Core-Suche (Flächendiagonalen in Int64).
    public static let maximumEdge = Int(Int32.max)

    /// Führt einen geprüften Suchauftrag aus und zählt Tripel im selben Lauf.
    /// - Parameter configuration: Unveränderliche globale Suchkonfiguration.
    /// - Returns: Nach a/b/c sortierte Ziegel einschließlich Skalierungen; direkte Brute Force hat keinen Tripelcount.
    /// - Throws: CancellationError bei Task-Abbruch.
    public static func search(_ configuration: BrickSearchConfiguration) async throws -> BrickScanResult {
        try Task.checkCancellation()
        if configuration.mode == .sidePairs {
            let result = try await searchParallelWithCounts(configuration, parallel: configuration.parallel)
            try Task.checkCancellation()
            return result
        }
        let result: BrickScanResult
        switch configuration.algorithm {
        case .euclid:
            result = try EuclidBrickScanner.buildBricks(
                aStart: configuration.edges.lowerBound, aEnd: configuration.edges.upperBound,
                checkCancellation: { try Task.checkCancellation() }
            )
        case .bruteForce:
            result = try BrickScanResult(bricks: BruteForceBrickScanner.scan(
                from: configuration.edges.lowerBound, to: configuration.edges.upperBound,
                filters: configuration.filters, checkCancellation: { try Task.checkCancellation() }
            ), tripletCount: nil)
        }
        try Task.checkCancellation()
        return result
    }
}
