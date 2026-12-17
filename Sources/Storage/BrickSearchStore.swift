import EulerZiegelCore
import Foundation

/// Ergebnisablage für Läufe, abgeschlossene Bereiche und primitive Ziegel.
///
/// Außerhalb des Core: Der Core liefert Suchvertrag, Abdeckung und Bereichsergebnisse,
/// die Ablage hält sie fest; Speichertechniken (Datei, SQL) setzen dieses Protokoll um.
/// Eine Ablage kann mehrere Ergebnisreihen enthalten (`BrickSearch.Contract.series`).
protocol BrickSearchStore {
    /// Abgeschlossene Bereiche für einen Lauf mit diesem Vertrag.
    /// - Parameter contract: Vertrag des geplanten Laufs.
    /// - Returns: Abdeckung des Bestands; leer bei neuer Ablage.
    /// - Throws: Lesefehler der Ablage.
    func coverage(for contract: BrickSearch.Contract) throws -> BrickSearch.Coverage

    /// Hält einen begonnenen Lauf fest.
    /// - Parameter run: Lauf mit Status `running`.
    /// - Throws: Bei nicht fortsetzbarem Vertrag oder Schreibfehlern.
    mutating func begin(_ run: BrickSearchRun) throws

    /// Legt einen abgeschlossenen Bereich mit seinen primitiven Ziegeln ab.
    /// - Parameters:
    ///   - batch: Bereichsergebnis aus `EulerCore.batches`.
    ///   - run: Kennung des laufenden Laufs.
    /// - Throws: Bei Überlappung, unbekanntem Lauf oder Schreibfehlern.
    mutating func record(_ batch: BrickSearch.Batch, run: UUID) throws

    /// Schließt einen Lauf mit Dauer und Status ab.
    /// - Parameters:
    ///   - run: Laufkennung.
    ///   - seconds: Dauer in Sekunden.
    ///   - status: Abschlussstatus.
    /// - Throws: Bei unbekanntem Lauf oder Schreibfehlern.
    mutating func finish(run: UUID, seconds: Double, status: BrickSearchRunStatus) throws
}

/// Ergebnisablage, die Prüfläufe gegen ihren Bestand unterstützt.
protocol BrickSearchCheckStore: BrickSearchStore {
    /// Abgelegte Bereiche einer Reihe ohne bestandene Prüfung durch dieses Prüfverfahren.
    /// - Parameters:
    ///   - series: Geprüfte Ergebnisreihe.
    ///   - checker: Vertrag des Prüfverfahrens; Suchweg und Optionen bestimmen „dieselbe Prüfung“.
    /// - Returns: Bereiche aufsteigend.
    /// - Throws: Bei unbekannter Reihe.
    func uncheckedRanges(series: String, checker: BrickSearch.Contract) throws -> [ClosedRange<Edge>]

    /// Primitive Ziegel einer Reihe in einem abgelegten Bereich.
    /// - Parameters:
    ///   - series: Ergebnisreihe.
    ///   - range: Abgelegter Bereich.
    /// - Returns: Ziegel aufsteigend.
    func storedBricks(series: String, in range: ClosedRange<Edge>) throws -> [Brick]

    /// Legt das Ergebnis eines geprüften Bereichs ab.
    /// - Parameters:
    ///   - check: Prüfergebnis.
    ///   - run: Kennung des laufenden Prüflaufs.
    ///   - elapsed: Rechenzeit des Prüfverfahrens für diesen Bereich (`BrickSearch.Batch.elapsed`).
    mutating func record(_ check: BrickSearch.Check, run: UUID, elapsed: Duration) throws
}
