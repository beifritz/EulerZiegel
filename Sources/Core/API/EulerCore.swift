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

/// Namensraum der öffentlichen Suchtypen, z. B. `BrickSearch.Configuration`, `BrickSearch.Path`.
///
/// Die kurzen Namen kollidieren so nicht mit SwiftUI (`Path`), Foundation (`Progress`) oder
/// Swift (`Error`). Der Einstieg in die Suche bleibt `EulerCore.batches`.
public enum BrickSearch {}

extension BrickSearch {
    /// Optionale Zusatzleistungen eines Suchlaufs; standardmäßig ausgeschaltet.
    public struct AddOns: Sendable {
        /// Übergeordneter Schalter für alle Zusatzleistungen.
        public let enabled: Bool
        /// Ob innerhalb eines Bereichs auf Abbruch geprüft wird, sofern der Suchweg
        /// Hooks verwendet; zwischen Bereichen wird stets geprüft.
        public let cancellation: Bool
        /// Arbeitsstand, sofern Fortschritt gewünscht ist.
        public let progress: BrickSearch.Progress?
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
        public init(enabled: Bool = false, cancellation: Bool = false, progress: BrickSearch.Progress? = nil, tripletCount: Bool = false, sidePairCapacity: Int = 0, filterStatistics: Bool = false, signposts: Bool = false) {
            self.enabled = enabled
            self.cancellation = cancellation
            self.progress = progress
            self.tripletCount = tripletCount
            self.sidePairCapacity = sidePairCapacity
            self.filterStatistics = filterStatistics
            self.signposts = signposts
        }

        /// Prüft die Add-on-Einstellungen unabhängig vom Hauptschalter.
        /// - Throws: `BrickSearch.Error.invalidSidePairCapacity` bei negativer Reservierung.
        public func validate() throws(BrickSearch.Error) {
            guard sidePairCapacity >= 0 else { throw .invalidSidePairCapacity }
        }
    }
}

extension BrickSearch {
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
            let keys = BrickSearch.Path.all.first { $0.id == path }?.options.map(\.key) ?? []
            return keys.isEmpty ? "keine" : keys.joined(separator: ", ")
        }
    }
}

/// Die öffentliche Fassade für die Euler-Ziegel-Suche.
///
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
    public static func batches(_ configuration: BrickSearch.Configuration, addOns: BrickSearch.AddOns = .init()) -> AsyncThrowingStream<BrickSearch.Batch, any Error> {
        do {
            try addOns.validate()
        } catch {
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }
        let progress = addOns.enabled ? addOns.progress : nil
        // Kategorie „Points of Interest“: erscheint im Time-Profiler-Template ohne zusätzliches Instrument.
        let signposter = addOns.enabled && addOns.signposts ? OSSignposter(subsystem: "de.beifritz.EulerZiegel", category: .pointsOfInterest) : nil
        return RangeExecutor.batches(configuration, makeWorker: { try SearchDispatcher.prepare(configuration, addOns: addOns) },
                                     progress: progress, signposter: signposter)
    }
}
