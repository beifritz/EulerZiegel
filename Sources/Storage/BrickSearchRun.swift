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
