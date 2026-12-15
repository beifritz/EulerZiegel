import EulerZiegelCore
import Foundation

/// Abschlussstatus eines Laufs.
enum BrickSearchRunStatus: String, Codable, Sendable {
    /// Der Lauf ist begonnen und noch nicht abgeschlossen (oder unerwartet beendet).
    case running
    /// Alle ausgewählten Bereiche wurden abgelegt.
    case finished
    /// Der Lauf wurde abgebrochen; gelieferte Bereiche bleiben gültig.
    case cancelled
    /// Der Lauf endete mit einem Fehler; gelieferte Bereiche bleiben gültig.
    case failed
}

/// Metadaten eines Suchlaufs in einer Ergebnisablage: Herkunft (Profil, Suchvertrag, Git-Stand) und Verlauf.
struct BrickSearchRun: Sendable, Codable, Equatable, Identifiable {
    /// Laufkennung; abgelegte Bereiche verweisen darauf.
    let id: UUID
    /// Name des verwendeten Profils.
    let profileName: String
    /// Suchvertrag dieses Laufs einschließlich Core-Version.
    let contract: BrickSearchContract
    /// Startzeitpunkt.
    let startedAt: Date
    /// Git-Stand des ausführenden Builds; nil, wenn unbekannt.
    let gitRevision: String?
    /// Bei einem Prüflauf die geprüfte Ergebnisreihe; nil bei einem Suchlauf.
    ///
    /// Ein Prüflauf trägt den Vertrag des Prüfverfahrens und legt keine Funde ab.
    let checkedSeries: String?
    /// Dauer in Sekunden; nil, solange der Lauf nicht abgeschlossen ist.
    var seconds: Double?
    /// Abschlussstatus.
    var status: BrickSearchRunStatus

    /// Erstellt einen begonnenen Lauf.
    /// - Parameters:
    ///   - id: Laufkennung.
    ///   - profileName: Profilname.
    ///   - contract: Suchvertrag des Laufs.
    ///   - startedAt: Startzeitpunkt.
    ///   - gitRevision: Git-Stand des Builds; standardmäßig `EulerCore.gitRevision`.
    ///   - checkedSeries: Geprüfte Ergebnisreihe bei einem Prüflauf; nil bei einem Suchlauf.
    init(id: UUID = UUID(), profileName: String, contract: BrickSearchContract, startedAt: Date = .now,
                gitRevision: String? = EulerCore.gitRevision, checkedSeries: String? = nil) {
        self.id = id
        self.profileName = profileName
        self.contract = contract
        self.startedAt = startedAt
        self.gitRevision = gitRevision
        self.checkedSeries = checkedSeries
        self.seconds = nil
        self.status = .running
    }
}

/// Ergebnisablage für Läufe, abgeschlossene Bereiche und primitive Ziegel.
///
/// Außerhalb des Core: Der Core liefert Suchvertrag, Abdeckung und Bereichsergebnisse,
/// die Ablage hält sie fest; Speichertechniken (Datei, SQL) setzen dieses Protokoll um.
/// Eine Ablage kann mehrere Ergebnisreihen enthalten (`BrickSearchContract.series`).
protocol BrickSearchStore {
    /// Abgeschlossene Bereiche für einen Lauf mit diesem Vertrag.
    /// - Parameter contract: Vertrag des geplanten Laufs.
    /// - Returns: Abdeckung des Bestands; leer bei neuer Ablage.
    /// - Throws: Lesefehler der Ablage.
    func coverage(for contract: BrickSearchContract) throws -> BrickSearchCoverage

    /// Hält einen begonnenen Lauf fest.
    /// - Parameter run: Lauf mit Status `running`.
    /// - Throws: Bei nicht fortsetzbarem Vertrag oder Schreibfehlern.
    mutating func begin(_ run: BrickSearchRun) throws

    /// Legt einen abgeschlossenen Bereich mit seinen primitiven Ziegeln ab.
    /// - Parameters:
    ///   - batch: Bereichsergebnis aus `EulerCore.batches`.
    ///   - run: Kennung des laufenden Laufs.
    /// - Throws: Bei Überlappung, unbekanntem Lauf oder Schreibfehlern.
    mutating func record(_ batch: BrickSearchBatch, run: UUID) throws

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
    func uncheckedRanges(series: String, checker: BrickSearchContract) throws -> [ClosedRange<Edge>]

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
    mutating func record(_ check: BrickSearchCheck, run: UUID) throws
}

