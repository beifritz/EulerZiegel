import EulerZiegelCore
import Foundation

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
    let profile: RunProfile
    let configuration: EulerCore.Configuration
    let showAll: Bool
    /// Ob eine Ergebnisablage benutzt wird (`--store`, `--check`, `--series`); sonst keine Datenbank.
    var usesStore = false
    /// Eigener Pfad der Ablage (`--store <Datei>`); nil bedeutet die zentrale Datenbank.
    var storePath: String? = nil
    /// Zu prüfende Reihe (`--check <id|Name>`); die Suchargumente beschreiben dann das Prüfverfahren.
    var checkSeries: String? = nil
    /// Nur die Reihen der Ablage auflisten (`--series`).
    var listSeries = false
    /// Mit `--check` auch bereits bestandene Bereiche erneut prüfen (`--recheck`), z. B. für Wiederholungsmessungen.
    var recheck = false
    /// Ob Bereiche größter Kanten ausdrücklich gewählt sind (`--ranges` oder Profil);
    /// sonst prüft `--check` alle abgelegten Bereiche.
    var hasExplicitRange = false
    /// Ob Worker und Bereichsgröße mit `--tune` vorgeschlagen wurden.
    var tuned = false

    /// Liest CLI-Argumente und lädt bei Bedarf das Profil.
    /// - Parameters:
    ///   - arguments: Argumente ohne Programmnamen.
    ///   - processors: Aktive Prozessorkerne für `--tune`.
    /// - Returns: Validierte Such- und Ausgabeoptionen.
    /// - Throws: Ein Argument-, Datei- oder Profilfehler.
    static func parse(_ arguments: [String],
                      processors: Int = ProcessInfo.processInfo.activeProcessorCount) throws -> CLIOptions {
        var profile = RunProfile(ranges: [.init(start: 1, end: 100)])
        var profilePath: String?
        var hasSearchArguments = false
        var showAll = false
        var usesStore = false
        var storeGiven = false
        var storePath: String?
        var checkSeries: String?
        var listSeries = false
        var recheck = false
        var hasExplicitRange = false
        var tune = false
        var workersGiven = false
        var rangeSizeGiven = false
        var addOnsOverride: Bool?
        // Ausführungsparameter: gilt auch zusammen mit --profile.
        var priorityOverride: EulerCore.Priority?
        var modeGiven = false
        // Einzelne Add-ons aus dem Katalog; werden nach dem Laden eines Profils angewandt.
        var addOnOverrides: [(inout RunProfile.AddOns) -> Void] = []
        var index = 0

        while index < arguments.count {
            let argument = arguments[index]
            if ["--all", "--series", "--recheck", "--tune"].contains(argument) {
                switch argument {
                case "--all": showAll = true
                case "--tune": tune = true
                case "--series": listSeries = true; usesStore = true
                default: recheck = true
                }
                index += 1
                continue
            }
            // `--store` ohne Pfad (Ende oder folgendes `--…`) meint die zentrale Datenbank.
            if argument == "--store" {
                guard !storeGiven else { throw ProfileError(message: "--store nur einmal angeben.") }
                storeGiven = true
                usesStore = true
                if index + 1 < arguments.count, !arguments[index + 1].hasPrefix("--") {
                    guard !arguments[index + 1].isEmpty else { throw ProfileError(message: "Datenbankpfad ist leer.") }
                    storePath = arguments[index + 1]
                    index += 2
                } else {
                    index += 1
                }
                continue
            }
            guard index + 1 < arguments.count else {
                throw ProfileError(message: "Wert für '\(argument)' fehlt.")
            }
            let value = arguments[index + 1]
            switch argument {
            case "--profile":
                guard profilePath == nil, !value.isEmpty else {
                    throw ProfileError(
                        message: "Genau einen Profilpfad angeben."
                    )
                }
                profilePath = value
            case "--min-edge", "--workers", "--range-size":
                guard let number = try? Int(value, format: .number) else {
                    throw ProfileError(
                        message: "'\(argument)' erwartet eine ganze Zahl."
                    )
                }
                switch argument {
                case "--min-edge": profile.search.minEdge = number
                case "--workers": profile.run.workers = number; workersGiven = true
                default: profile.run.rangeSize = number; rangeSizeGiven = true
                }
                hasSearchArguments = true
            case "--check":
                guard checkSeries == nil, !value.isEmpty else {
                    throw ProfileError(message: "Genau eine Reihe für --check angeben (id oder Name).")
                }
                checkSeries = value
                usesStore = true
            case "--ranges":
                profile.run.ranges = try RunProfile.EdgeRange.list(value)
                hasExplicitRange = true
                hasSearchArguments = true
            case "--algo":
                guard let algorithm = EulerCore.Algorithm(rawValue: value) else {
                    throw ProfileError(message: "Algorithmus muss einer von \(EulerCore.Algorithm.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                profile.search.algorithm = algorithm
                hasSearchArguments = true
            case "--mode":
                guard let mode = EulerCore.Mode(rawValue: value) else {
                    throw ProfileError(message: "Modus muss einer von \(EulerCore.Mode.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                profile.search.mode = mode
                modeGiven = true
                hasSearchArguments = true
            case "--option":
                let parts = value.split(separator: "=", maxSplits: 1).map(String.init)
                guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
                    throw ProfileError(message: "'--option' erwartet <Achse>=<Wert>, z. B. parity=on.")
                }
                profile.search.options[parts[0]] = parts[1]
                hasSearchArguments = true
            case "--priority":
                guard let priority = EulerCore.Priority(rawValue: value) else {
                    throw ProfileError(message: "Priorität muss eine von \(EulerCore.Priority.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                priorityOverride = priority
            case "--add-ons":
                guard value == "on" || value == "off" else {
                    throw ProfileError(message: "'\(argument)' erwartet on oder off.")
                }
                addOnsOverride = value == "on"
            default:
                guard let descriptor = AddOnCatalog.descriptor(cliOption: argument) else {
                    throw ProfileError(message: "Unbekanntes Argument: \(argument).")
                }
                switch descriptor.kind {
                case .toggle(let keyPath):
                    guard value == "on" || value == "off" else {
                        throw ProfileError(message: "'\(argument)' erwartet on oder off.")
                    }
                    let isOn = value == "on"
                    addOnOverrides.append { $0[keyPath: keyPath] = isOn }
                case .count(let keyPath):
                    guard let number = try? Int(value, format: .number) else {
                        throw ProfileError(message: "\(descriptor.guiLabel) erwartet eine ganze Zahl.")
                    }
                    addOnOverrides.append { $0[keyPath: keyPath] = number }
                }
            }
            index += 2
        }
        // Ohne --mode gilt der bevorzugte Weg des gewählten Verfahrens.
        if !modeGiven { profile.search.mode = profile.search.algorithm.preferredMode }

        if let profilePath {
            guard !hasSearchArguments else {
                throw ProfileError(
                    message:
                        "--profile kann nicht mit Suchargumenten kombiniert werden (Ausgabe- und Add-on-Optionen sind erlaubt)."
                )
            }
            profile = try RunProfileStore.load(
                from: URL(fileURLWithPath: profilePath)
            )
            hasExplicitRange = true
        }
        if let addOnsOverride { profile.addOns.enabled = addOnsOverride }
        if let priorityOverride { profile.run.priority = priorityOverride }
        for override in addOnOverrides { override(&profile.addOns) }
        if tune {
            // Ohne --ranges prüft --check die abgelegten Bereiche; die kennt der Vorschlag nicht.
            guard checkSeries == nil || hasExplicitRange else {
                throw ProfileError(message: "--tune mit --check nur zusammen mit --ranges angeben.")
            }
            let given = profile.run
            profile.suggestParallelism(processors: processors)
            // Ausdrücklich angegebene Werte haben Vorrang.
            if workersGiven { profile.run.workers = given.workers }
            if rangeSizeGiven { profile.run.rangeSize = given.rangeSize }
        }
        let configuration = try profile.configuration()
        guard checkSeries == nil || !listSeries else {
            throw ProfileError(message: "--check und --series nicht zusammen angeben.")
        }
        guard !recheck || checkSeries != nil else {
            throw ProfileError(message: "--recheck nur zusammen mit --check angeben.")
        }
        return CLIOptions(profile: profile, configuration: configuration, showAll: showAll, usesStore: usesStore,
                          storePath: storePath, checkSeries: checkSeries, listSeries: listSeries, recheck: recheck,
                          hasExplicitRange: hasExplicitRange, tuned: tune)
    }
}
