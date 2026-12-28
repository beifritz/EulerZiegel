import EulerZiegelCore
import Foundation

/// Abschlussstatus eines Laufs.
enum RunStatus: String, Codable, Sendable {
    /// Der Lauf ist begonnen und rechnet noch.
    case running
    /// Alle ausgewählten Bereiche wurden abgelegt.
    case finished
    /// Der Lauf wurde abgebrochen; gelieferte Bereiche bleiben gültig.
    case cancelled
    /// Der Lauf endete mit einem Fehler; gelieferte Bereiche bleiben gültig.
    case failed
    /// Nur gelesen, nie gespeichert: Der Lauf steht als `running` in der Ablage, aber kein
    /// Prozess hält ihn mehr (`RunLock`), etwa nach Absturz oder `kill -9`. Gesicherte
    /// Bereiche bleiben gültig, die übrigen rechnet der nächste Lauf nach.
    case interrupted
}

/// Abgelegter Lauf (Such- oder Prüflauf, Tabelle `runs`) in einer Ergebnisablage: Herkunft (Profil, Suchvertrag, Git-Stand) und Verlauf.
struct RunRecord: Sendable, Codable, Equatable, Identifiable {
    /// Laufkennung; abgelegte Bereiche verweisen darauf.
    let id: UUID
    /// Name des verwendeten Profils.
    let profileName: String
    /// Suchvertrag dieses Laufs einschließlich Core-Version.
    let contract: EulerCore.Contract
    /// Startzeitpunkt.
    let startedAt: Date
    /// Git-Stand des ausführenden Builds; nil, wenn unbekannt.
    let gitRevision: String?
    /// Bei einem Prüflauf die geprüfte Ergebnisreihe; nil bei einem Suchlauf.
    ///
    /// Ein Prüflauf trägt den Vertrag des Prüfverfahrens und legt keine Funde ab.
    let checkedSeries: String?
    /// Ausführungsparameter; nil bei Läufen aus Schemaversion 3 oder älter (unbekannt).
    let execution: Execution?
    /// Rechner und Build; nil bei Läufen aus Schemaversion 3 oder älter (unbekannt).
    let host: Host?
    /// Aktive Dauer in Sekunden ohne bestätigte Pausen. Bis zum Abschluss nil.
    var seconds: Double?
    /// Abschlussstatus.
    var status: RunStatus

    /// Erstellt einen begonnenen Lauf.
    /// - Parameters:
    ///   - id: Laufkennung.
    ///   - profileName: Profilname.
    ///   - contract: Suchvertrag des Laufs.
    ///   - startedAt: Startzeitpunkt.
    ///   - gitRevision: Git-Stand des Builds; standardmäßig `EulerCore.gitRevision`.
    ///   - checkedSeries: Geprüfte Ergebnisreihe bei einem Prüflauf; nil bei einem Suchlauf.
    ///   - execution: Tatsächlich verwendete Ausführungsparameter; nil, wenn unbekannt.
    ///   - host: Rechner und Build; standardmäßig der laufende Prozess.
    init(id: UUID = UUID(), profileName: String, contract: EulerCore.Contract, startedAt: Date = .now,
         gitRevision: String? = EulerCore.gitRevision, checkedSeries: String? = nil,
         execution: Execution? = nil, host: Host? = .current) {
        self.id = id
        self.profileName = profileName
        self.contract = contract
        self.startedAt = startedAt
        self.gitRevision = gitRevision
        self.checkedSeries = checkedSeries
        self.execution = execution
        self.host = host
        self.seconds = nil
        self.status = .running
    }

    /// Ausführungsparameter eines Laufs; sie ändern den Suchvertrag nicht.
    struct Execution: Sendable, Codable, Equatable {
        /// Maximale Workerzahl.
        let workers: Int
        /// Paketgröße; bei Prüfläufen der längste geprüfte Bereich.
        let rangeSize: Int
        /// Geplante Bereichsauswahl dieses Laufs (bei Fortsetzung nur die fehlenden Bereiche).
        let selection: [ClosedRange<Edge>]
        /// Aktive Add-ons als Text, z. B. `cancellation,progress,sidePairCapacity=64`; `-` ohne.
        let addOns: String
        /// Task-Priorität der Rechentasks; nil bei Läufen vor Schemaversion 6.
        let priority: EulerCore.Priority?

        /// Übernimmt die Parameter der tatsächlich ausgeführten Konfiguration.
        /// - Parameters:
        ///   - configuration: Ausgeführte Konfiguration.
        ///   - addOns: Verwendete Add-on-Einstellungen.
        init(configuration: EulerCore.Configuration, addOns: EulerCore.AddOns) {
            self.init(workers: configuration.workers, rangeSize: configuration.rangeSize,
                      selection: configuration.selection, addOns: Self.text(addOns), priority: configuration.priority)
        }

        /// Erstellt Parameter aus gespeicherten Werten.
        init(workers: Int, rangeSize: Int, selection: [ClosedRange<Edge>], addOns: String,
             priority: EulerCore.Priority? = nil) {
            self.workers = workers
            self.rangeSize = rangeSize
            self.selection = selection
            self.addOns = addOns
            self.priority = priority
        }

        /// Aktive Add-ons in Reihenfolge von `EulerCore.AddOn.allCases`.
        /// - Parameter addOns: Add-on-Einstellungen; ohne Hauptschalter ist keines aktiv.
        /// - Returns: Kommagetrennte Namen, `sidePairCapacity` mit Wert; `-` ohne aktive Add-ons.
        static func text(_ addOns: EulerCore.AddOns) -> String {
            guard addOns.enabled else { return "-" }
            let active = EulerCore.AddOn.allCases.compactMap { addOn -> String? in
                switch addOn {
                case .cancellation: addOns.cancellation ? addOn.rawValue : nil
                case .progress: addOns.progress != nil ? addOn.rawValue : nil
                case .signposts: addOns.signposts ? addOn.rawValue : nil
                case .tripletCount: addOns.tripletCount ? addOn.rawValue : nil
                case .sidePairCapacity: addOns.sidePairCapacity > 0 ? "\(addOn.rawValue)=\(addOns.sidePairCapacity)" : nil
                case .filterStatistics: addOns.filterStatistics ? addOn.rawValue : nil
                }
            }
            return active.isEmpty ? "-" : active.joined(separator: ",")
        }

        /// Kurztext für CLI und GUI, z. B. `Worker 2 | Paketgröße 500 | Add-ons cancellation`.
        var summary: String {
            String(localized: "Worker \(workers.formatted(.number)) | Paketgröße \(rangeSize.formatted(.number)) | Add-ons \(addOns)")
        }

        /// Auswahl als lesbarer Text, z. B. `1–500, 1.001–2.000`.
        var selectionText: String {
            selection.map { "\($0.lowerBound.formatted(.number))–\($0.upperBound.formatted(.number))" }.joined(separator: ", ")
        }
    }

    /// Rechner und Build, auf dem ein Lauf ausgeführt wurde.
    struct Host: Sendable, Codable, Equatable {
        /// Build-Konfiguration des ausführenden Programms: `debug` oder `release`.
        let build: String
        /// Mac-Modell (`hw.model`), z. B. `Mac15,8`.
        let model: String
        /// Anzahl aktiver Prozessorkerne.
        let cores: Int
        /// macOS-Version, z. B. `26.2.0`.
        let osVersion: String

        /// Der laufende Prozess.
        static let current: Host = {
            #if DEBUG
            let build = "debug"
            #else
            let build = "release"
            #endif
            var size = 0
            sysctlbyname("hw.model", nil, &size, nil, 0)
            var buffer = [CChar](repeating: 0, count: max(size, 1))
            let model = sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0
                ? String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self) : "?"
            let info = ProcessInfo.processInfo
            let version = info.operatingSystemVersion
            return Host(build: build, model: model, cores: info.activeProcessorCount,
                        osVersion: "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)")
        }()

        /// Kurztext für CLI und GUI, z. B. `release | Mac15,8 | 10 Kerne | macOS 26.2.0`.
        var summary: String { String(localized: "\(build) | \(model) | \(cores) Kerne | macOS \(osVersion)") }
    }
}

extension Duration {
    /// Dauer in Sekunden für Ablage und Anzeige.
    var inSeconds: Double {
        Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}
