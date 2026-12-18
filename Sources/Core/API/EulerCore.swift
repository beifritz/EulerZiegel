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
import os

extension EulerCore {
    /// Optionale Zusatzleistungen eines Suchlaufs; standardmäßig ausgeschaltet.
    public struct AddOns: Sendable {
        /// Übergeordneter Schalter für alle Zusatzleistungen.
        public let enabled: Bool
        /// Ob innerhalb eines Bereichs auf Abbruch geprüft wird, sofern der Suchweg
        /// Hooks verwendet; zwischen Bereichen wird stets geprüft.
        public let cancellation: Bool
        /// Arbeitsstand, sofern Fortschritt gewünscht ist.
        public let progress: EulerCore.Progress?
        /// Ob die Tripelzahl erfasst wird, sofern der Suchweg sie unterstützt.
        public let tripletCount: Bool

        /// Reservierte Plätze pro belegter Seitenpaarzeile; 0 deaktiviert die Reservierung.
        public let sidePairCapacity: Int
        /// Ob Brute Force und Gauß ihre Arbeitsschritte zählen; beobachtend, ohne Einfluss auf Ergebnisse.
        public let filterStatistics: Bool
        /// Ob Vorbereitung und Bereiche als Signpost-Intervalle für Instruments markiert werden.
        public let signposts: Bool

        /// Erstellt die Einstellungen für die Zusatzleistungen.
        /// - Parameters:
        ///   - enabled: Aktiviert die ausgewählten Zusatzleistungen.
        ///   - cancellation: Prüft innerhalb eines Bereichs auf Abbruch, sofern der Suchweg Hooks verwendet.
        ///   - progress: Optionaler Arbeitsstand für diesen Suchlauf.
        ///   - tripletCount: Erfasst die Tripelzahl, sofern der Suchweg sie unterstützt.
        ///   - sidePairCapacity: Nichtnegative Anzahl reservierter Plätze je Seitenpaarzeile.
        ///   - filterStatistics: Zählt bei Brute Force die Filter-, bei Gauß die Zerlegungs- und Prüfschritte.
        ///   - signposts: Markiert Vorbereitung und Bereiche für Instruments.
        public init(enabled: Bool = false, cancellation: Bool = false, progress: EulerCore.Progress? = nil, tripletCount: Bool = false, sidePairCapacity: Int = 0, filterStatistics: Bool = false, signposts: Bool = false) {
            self.enabled = enabled
            self.cancellation = cancellation
            self.progress = progress
            self.tripletCount = tripletCount
            self.sidePairCapacity = sidePairCapacity
            self.filterStatistics = filterStatistics
            self.signposts = signposts
        }

        /// Prüft die Add-on-Einstellungen unabhängig vom Hauptschalter.
        /// - Throws: `EulerCore.Error.invalidSidePairCapacity` bei negativer Reservierung.
        public func validate() throws(EulerCore.Error) {
            guard sidePairCapacity >= 0 else { throw .invalidSidePairCapacity }
        }
    }
}

extension EulerCore {
    /// Konfigurationsfehler der asynchronen Suche; Abbruch wirft separat CancellationError.
    public enum Error: LocalizedError, Equatable, Sendable {
        /// Die globalen Kantengrenzen sind ungültig (`start < 1`, `end < start` oder `end > maximumEdge`).
        case invalidEdgeRange(start: Edge, end: Edge)
        /// Workerzahl oder Bereichsgröße ist nicht positiv.
        case invalidParallelConfiguration
        /// Die Bereichsauswahl ist leer.
        case emptySelection
        /// Ein ausgewählter Bereich liegt nicht innerhalb der globalen Grenzen.
        case selectionOutsideEdges(ClosedRange<Edge>, edges: ClosedRange<Edge>)
        /// Zwei aufeinanderfolgende Bereiche sind nicht aufsteigend oder überlappen sich.
        case overlappingSelection(ClosedRange<Edge>, ClosedRange<Edge>)
        /// Die Reservierungsgröße ist negativ.
        case invalidSidePairCapacity
        /// Für Verfahren und Ausführungsart gibt es keinen Suchweg.
        case unsupportedPath(String)
        /// Der Suchweg kennt die Optionsachse nicht.
        case unknownOption(key: String, path: String)
        /// Der Wert ist für die Achse nicht zulässig.
        case invalidOptionValue(key: String, value: String, allowed: [String])

        /// Verständliche Erklärung einer ungültigen Suchkonfiguration.
        public var errorDescription: String? {
            switch self {
            case .invalidEdgeRange(let start, let end):
                "Kanten \(start)...\(end): Kanten müssen zwischen 1 und \(EulerCore.maximumEdge) liegen; Ende muss mindestens Start sein."
            case .invalidParallelConfiguration: "Workerzahl und Bereichsgröße müssen größer als null sein."
            case .emptySelection: "Mindestens einen Bereich angeben."
            case .selectionOutsideEdges(let range, let edges):
                "Bereich \(range.lowerBound)...\(range.upperBound) liegt außerhalb der Kantengrenzen \(edges.lowerBound)...\(edges.upperBound) (kleinste Kante bis Obergrenze)."
            case .overlappingSelection(let first, let second):
                "Bereiche \(first.lowerBound)...\(first.upperBound) und \(second.lowerBound)...\(second.upperBound) müssen aufsteigend sein und dürfen sich nicht überlappen."
            case .invalidSidePairCapacity: "Die Seitenpaar-Reservierung darf nicht negativ sein."
            case .unsupportedPath(let path): "Suchweg \(path) existiert nicht."
            case .unknownOption(let key, let path):
                "Option \(key) gibt es bei \(path) nicht; zulässig: \(Self.optionKeys(of: path))."
            case .invalidOptionValue(let key, let value, let allowed): "Option \(key)=\(value) ist ungültig; zulässig: \(allowed.joined(separator: ", "))."
            }
        }

        /// Achsenschlüssel eines Suchwegs für Fehlermeldungen.
        private static func optionKeys(of path: String) -> String {
            let keys = EulerCore.Path.all.first { $0.id == path }?.options.map(\.key) ?? []
            return keys.isEmpty ? "keine" : keys.joined(separator: ", ")
        }
    }
}

/// Die öffentliche Fassade für die Euler-Ziegel-Suche und Namensraum ihrer Typen,
/// z. B. `EulerCore.Configuration`, `EulerCore.Path`, `EulerCore.Progress`.
///
/// Die kurzen Namen kollidieren so nicht mit SwiftUI (`Path`), Foundation (`Progress`) oder
/// Swift (`Error`); innerhalb von `EulerCore` meint `Error` daher `EulerCore.Error`.
/// Implementierungsdetails bleiben intern (`Algorithms`, `Search`, `AddOns`, `Math`).
public enum EulerCore {
    /// Größte Suchkante; begrenzt Quadratsummen und Int-Zwischenwerte.
    public static let maximumEdge: Edge = CoreGlobal.maximumEdge

    /// Liefert abgeschlossene Bereiche in Abschlussreihenfolge.
    /// - Parameters:
    ///   - configuration: Unveränderliche globale Suchkonfiguration.
    ///   - addOns: Optionale Zusatzleistungen; standardmäßig ausgeschaltet.
    /// - Returns: Asynchrone Folge disjunkter Bereichsergebnisse; sie meldet
    ///   Fehler und `CancellationError` bei Abbruch während der Iteration.
    public static func batches(_ configuration: EulerCore.Configuration, addOns: EulerCore.AddOns = .init()) -> AsyncThrowingStream<EulerCore.Batch, any Swift.Error> {
        do {
            return try startSearch(configuration, addOns: addOns).stream
        } catch {
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }
    }

    /// Liefert Pakete in Abschlussreihenfolge und leitet Stop auch während der Übergabe weiter.
    /// - Parameters:
    ///   - configuration: Geprüfter Suchauftrag.
    ///   - addOns: Zusatzleistungen des Laufs.
    ///   - deliver: Verarbeitet jeweils ein abgeschlossenes Paket.
    /// - Throws: Fehler der Suche oder Übergabe sowie CancellationError bei Abbruch.
    public static func forEachBatch(_ configuration: Configuration, addOns: AddOns,
                                    deliver: (Batch) async throws -> Void) async throws {
        try Task.checkCancellation()
        let run = try startSearch(configuration, addOns: addOns)
        try await withTaskCancellationHandler {
            defer { run.task.cancel() }
            for try await batch in run.stream {
                try Task.checkCancellation()
                try await deliver(batch)
            }
            try Task.checkCancellation()
        } onCancel: {
            run.task.cancel()
        }
    }

    private static func startSearch(_ configuration: Configuration, addOns: AddOns) throws
        -> (stream: AsyncThrowingStream<Batch, any Swift.Error>, task: Task<Void, Never>) {
        try addOns.validate()
        let progress = addOns.enabled ? addOns.progress : nil
        // Kategorie „Points of Interest“: erscheint im Time-Profiler-Template ohne zusätzliches Instrument.
        let signposter = addOns.enabled && addOns.signposts ? OSSignposter(subsystem: "de.beifritz.EulerZiegel", category: .pointsOfInterest) : nil
        return RangeExecutor.start(configuration, makeWorker: { try SearchDispatcher.prepare(configuration, addOns: addOns) },
                                     progress: progress, signposter: signposter)
    }
}
