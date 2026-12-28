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
        /// Workerzahl oder Paketgröße ist nicht positiv.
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

        /// Verständliche Erklärung einer ungültigen Suchkonfiguration. Kanten erscheinen ohne
        /// Tausenderpunkte, wie sie in Profil und CLI eingegeben werden.
        public var errorDescription: String? {
            switch self {
            case .invalidEdgeRange(let start, let end):
                String(localized: "Kanten \(String(start))...\(String(end)): Kanten müssen zwischen 1 und \(String(EulerCore.maximumEdge)) liegen; Ende muss mindestens Start sein.", bundle: #bundle)
            case .invalidParallelConfiguration: String(localized: "Workerzahl und Paketgröße müssen größer als null sein.", bundle: #bundle)
            case .emptySelection: String(localized: "Mindestens einen Bereich angeben.", bundle: #bundle)
            case .selectionOutsideEdges(let range, let edges):
                String(localized: "Bereich \(String(range.lowerBound))...\(String(range.upperBound)) liegt außerhalb der Kantengrenzen \(String(edges.lowerBound))...\(String(edges.upperBound)) (kleinste Kante bis Obergrenze).", bundle: #bundle)
            case .overlappingSelection(let first, let second):
                String(localized: "Bereiche \(String(first.lowerBound))...\(String(first.upperBound)) und \(String(second.lowerBound))...\(String(second.upperBound)) müssen aufsteigend sein und dürfen sich nicht überlappen.", bundle: #bundle)
            case .invalidSidePairCapacity: String(localized: "Die Seitenpaar-Reservierung darf nicht negativ sein.", bundle: #bundle)
            case .unsupportedPath(let path): String(localized: "Suchweg \(path) existiert nicht.", bundle: #bundle)
            case .unknownOption(let key, let path):
                String(localized: "Option \(key) gibt es bei \(path) nicht; zulässig: \(Self.optionKeys(of: path)).", bundle: #bundle)
            case .invalidOptionValue(let key, let value, let allowed):
                String(localized: "Option \(key)=\(value) ist ungültig; zulässig: \(allowed.joined(separator: ", ")).", bundle: #bundle)
            }
        }

        /// Achsenschlüssel eines Suchwegs für Fehlermeldungen.
        private static func optionKeys(of path: String) -> String {
            let keys = EulerCore.Path.all.first { $0.id == path }?.options.map(\.key) ?? []
            return keys.isEmpty ? String(localized: "keine", bundle: #bundle) : keys.joined(separator: ", ")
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
    /// Größte Suchkante, deren doppelte Quadratzahl in `SquareSum` passt; begrenzt
    /// Quadratsummen und Int-Zwischenwerte.
    ///
    /// Zahlenvertrag für geprüfte Suchaufträge und öffentliche Ziegel. Der Core setzt eine
    /// Plattform mit mindestens 64 Bit breitem `Int` voraus. `EulerCore.Configuration` und
    /// `Brick(a:b:c:)` prüfen positive Kanten bis `maximumEdge`. Bereichsenden und
    /// Array-Indizes sind Teil dieser Grenzen; Workerzahl und Paketgröße sind unabhängig
    /// davon positive `Int`-Werte.
    ///
    /// Für zwei geprüfte Kanten passen ihre Quadratsumme in `SquareSum` und ihre
    /// ganzzahlige Flächendiagonale in `Int`. Ein Euklid-Parameter `m` ist höchstens
    /// die vierte Wurzel von `2 * maximumEdge²`. Damit sind auch `m²`, `n²` und
    /// `2 * m * n` in `Int` darstellbar. Primitive Katheten können die Suchgrenze
    /// überschreiten; erst nach Begrenzung auf die Suchkanten dürfen ihre Quadrate
    /// als gültige Flächensumme vorausgesetzt werden. Skalierungsfaktoren werden
    /// vor der Multiplikation durch die jeweilige Bereichsobergrenze begrenzt.
    ///
    /// Diese Grenzen garantieren weder verfügbaren Speicher noch die praktische
    /// Ausführbarkeit großer Suchräume oder die Darstellbarkeit beliebiger Mengen
    /// von Ergebnissen in einem `Int`-Zähler.
    public static let maximumEdge: Edge = Edge(integerSquareRoot(SquareSum.max / 2))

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
    ///   - control: Optionale Pausensteuerung für genau diesen Lauf.
    ///   - deliver: Verarbeitet jeweils ein abgeschlossenes Paket.
    /// - Throws: Fehler der Suche oder Übergabe sowie CancellationError bei Abbruch.
    public static func forEachBatch(_ configuration: Configuration, addOns: AddOns, control: RunControl? = nil,
                                    deliver: (Batch) async throws -> Void) async throws {
        try control?.begin()
        defer { control?.end() }
        try Task.checkCancellation()
        let run = try startSearch(configuration, addOns: addOns, control: control)
        try await withTaskCancellationHandler {
            defer { run.task.cancel() }
            for try await batch in run.stream {
                try Task.checkCancellation()
                try await deliver(batch)
                control?.delivered()
            }
            try Task.checkCancellation()
        } onCancel: {
            run.task.cancel()
        }
    }

    private static func startSearch(_ configuration: Configuration, addOns: AddOns, control: RunControl? = nil) throws
        -> (stream: AsyncThrowingStream<Batch, any Swift.Error>, task: Task<Void, Never>) {
        try addOns.validate()
        let progress = addOns.enabled ? addOns.progress : nil
        // Kategorie „Points of Interest“: erscheint im Time-Profiler-Template ohne zusätzliches Instrument.
        let signposter = addOns.enabled && addOns.signposts ? OSSignposter(subsystem: "de.beifritz.EulerZiegel", category: .pointsOfInterest) : nil
        return RangeExecutor.start(configuration, makeWorker: { try SearchDispatcher.prepare(configuration, addOns: addOns) },
                                     progress: progress, signposter: signposter, control: control)
    }
}

extension EulerCore {
    /// Steuert die Paketvergabe eines einzelnen Aufrufs von `forEachBatch`.
    /// Stop erfolgt weiterhin durch Abbruch des aufrufenden Tasks.
    public final class RunControl: @unchecked Sendable {
        /// Erst nach der letzten bestätigten Lieferung beginnt die Pausenzeit.
        public enum State: Sendable { case running, requested, paused, ended }

        private let lock = NSLock()
        private var phase: State = .running
        private var used = false
        private var outstanding = 0
        private var waiter: CheckedContinuation<Void, Never>?
        private var generation = 0
        private var pausedAt: ContinuousClock.Instant?
        private var excluded: Duration = .zero
        private let drain: (@Sendable () async -> Void)?

        /// - Parameter beforePause: Veröffentlicht noch gepufferte Ergebnisse vor der Bestätigung.
        public init(beforePause: (@Sendable () async -> Void)? = nil) {
            drain = beforePause
        }

        /// Aktueller Zustand der Paketvergabe.
        public var state: State { lock.withLock { phase } }

        /// Vergebene, noch nicht gelieferte Teilstücke. Eine angeforderte Pause gilt, sobald
        /// die Zahl 0 erreicht und gepufferte Ergebnisse veröffentlicht sind.
        public var outstandingChunks: Int { lock.withLock { outstanding } }

        /// Sperrt neue Pakete. Bereits vergebene Pakete laufen aus.
        public func pause() {
            lock.withLock {
                if phase == .running { phase = .requested }
            }
        }

        /// Hebt auch eine noch ausstehende Pausenanforderung auf.
        public func resume() { release(ending: false) }

        /// Aktive Laufzeit seit dem Start dieses Laufs, ohne bestätigte Pausen.
        public func elapsed(since start: ContinuousClock.Instant, until end: ContinuousClock.Instant = .now) -> Duration {
            lock.withLock { max(.zero, start.duration(to: min(pausedAt ?? end, end)) - excluded) }
        }

        /// Ein zweiter Produzent könnte die wartende Fortsetzung des ersten überschreiben.
        func begin() throws {
            try lock.withLock {
                guard !used else { throw ReusedControl() }
                used = true
            }
        }

        private struct ReusedControl: LocalizedError {
            var errorDescription: String? { String(localized: "Jeder Lauf benötigt eine eigene Pausensteuerung.", bundle: #bundle) }
        }

        func end() { release(ending: true) }

        private func release(ending: Bool) {
            let waiting = lock.withLock { () -> CheckedContinuation<Void, Never>? in
                guard phase != .ended else { return nil }
                generation += 1
                if let pausedAt { excluded += pausedAt.duration(to: .now) }
                pausedAt = nil
                phase = ending ? .ended : .running
                defer { waiter = nil }
                return waiter
            }
            waiting?.resume()
        }

        /// Vergabe und Pausenanforderung haben dieselbe Synchronisationsgrenze.
        func reserve() -> Bool {
            lock.withLock {
                guard phase == .running else { return false }
                outstanding += 1
                return true
            }
        }

        func delivered() {
            lock.withLock {
                outstanding -= 1
                if outstanding == 0, waiter != nil { confirmWhenDrained() }
            }
        }

        /// Ein einzelner Warte-Task lässt die Gruppe weitere Ergebnisse abnehmen.
        func waitForResume() async throws {
            await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    lock.withLock {
                        guard phase == .requested, !Task.isCancelled else {
                            continuation.resume()
                            return
                        }
                        waiter = continuation
                        if outstanding == 0 { confirmWhenDrained() }
                    }
                }
            } onCancel: { self.end() }
            try Task.checkCancellation()
            if state == .ended { throw CancellationError() }
        }

        /// Unter der Sperre aufrufen. Eine zurückgenommene Pause darf später nicht erneut greifen.
        private func confirmWhenDrained() {
            guard let drain else {
                pausedAt = .now
                phase = .paused
                return
            }
            let token = generation
            Task {
                await drain()
                lock.withLock {
                    guard generation == token, phase == .requested else { return }
                    pausedAt = .now
                    phase = .paused
                }
            }
        }
    }
}
