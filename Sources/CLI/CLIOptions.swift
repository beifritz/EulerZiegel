import EulerZiegelCore
import Foundation

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
    let profile: RunProfile
    let configuration: BrickSearchConfiguration
    let showAll: Bool
    /// Ob eine Ergebnisablage benutzt wird (`--store`, `--check`, `--series`); sonst keine Datenbank.
    var usesStore = false
    /// Eigener Pfad der Ablage (`--store <Datei>`); nil bedeutet die zentrale Datenbank.
    var storePath: String? = nil
    /// Zu prüfende Reihe (`--check <id|Name>`); die Suchargumente beschreiben dann das Prüfverfahren.
    var checkSeries: String? = nil
    /// Nur die Reihen der Ablage auflisten (`--series`).
    var listSeries = false
    /// Ob Bereiche größter Kanten ausdrücklich gewählt sind (`--start`/`--end`, `--ranges` oder Profil);
    /// sonst prüft `--check` alle abgelegten Bereiche.
    var hasExplicitRange = false

    var start: Edge { profile.run.start }
    var end: Edge { profile.run.end }

    /// Liest CLI-Argumente und lädt bei Bedarf das Profil.
    /// - Parameter arguments: Argumente ohne Programmnamen.
    /// - Returns: Validierte Such- und Ausgabeoptionen.
    /// - Throws: Ein Argument-, Datei- oder Profilfehler.
    static func parse(_ arguments: [String]) throws -> CLIOptions {
        var profile = RunProfile(end: 100)
        var profilePath: String?
        var hasSearchArguments = false
        var showAll = false
        var usesStore = false
        var storeGiven = false
        var storePath: String?
        var checkSeries: String?
        var listSeries = false
        var hasExplicitRange = false
        var hasStartEnd = false
        var addOnsOverride: Bool?
        // Einzelne Add-ons aus dem Katalog; werden nach dem Laden eines Profils angewandt.
        var addOnOverrides: [(inout RunProfile.AddOns) -> Void] = []
        var index = 0

        while index < arguments.count {
            let argument = arguments[index]
            if argument == "--all" || argument == "--series" {
                if argument == "--all" { showAll = true } else { listSeries = true; usesStore = true }
                index += 1
                continue
            }
            // `--store` ohne Pfad (Ende oder folgendes `--…`) meint die zentrale Datenbank.
            if argument == "--store" {
                guard !storeGiven else { throw ProfileError(message: "--store nur einmal angeben.") }
                storeGiven = true
                usesStore = true
                if index + 1 < arguments.count, !arguments[index + 1].hasPrefix("--") {
                    guard !arguments[index + 1].isEmpty else { throw ProfileError(message: "Ablagepfad ist leer.") }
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
            case "--start", "--end", "--min-edge", "--workers", "--range-size":
                guard let number = try? Int(value, format: .number) else {
                    throw ProfileError(
                        message: "'\(argument)' erwartet eine ganze Zahl."
                    )
                }
                switch argument {
                case "--start", "--end":
                    if argument == "--start" { profile.run.start = number } else { profile.run.end = number }
                    hasStartEnd = true
                    hasExplicitRange = true
                case "--min-edge": profile.run.minEdge = number
                case "--workers": profile.run.workers = number
                default: profile.run.rangeSize = number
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
                guard let algorithm = BrickSearchAlgorithm(rawValue: value) else {
                    throw ProfileError(message: "Algorithmus muss einer von \(BrickSearchAlgorithm.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                profile.search.algorithm = algorithm
                hasSearchArguments = true
            case "--mode":
                guard let mode = BrickSearchMode(rawValue: value) else {
                    throw ProfileError(message: "Modus muss einer von \(BrickSearchMode.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                profile.search.mode = mode
                hasSearchArguments = true
            case "--option":
                let parts = value.split(separator: "=", maxSplits: 1).map(String.init)
                guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
                    throw ProfileError(message: "'--option' erwartet <Achse>=<Wert>, z. B. parity=on.")
                }
                profile.search.options[parts[0]] = parts[1]
                hasSearchArguments = true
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
                    guard let number = try? Int(value, format: .number), number >= 0 else {
                        throw ProfileError(message: "\(descriptor.guiLabel) erwartet eine nichtnegative ganze Zahl.")
                    }
                    addOnOverrides.append { $0[keyPath: keyPath] = number }
                }
            }
            index += 2
        }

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
        for override in addOnOverrides { override(&profile.addOns) }
        guard !hasStartEnd || profile.run.ranges == nil else {
            throw ProfileError(message: "Entweder --start/--end oder --ranges angeben, nicht beides.")
        }
        let configuration = try profile.configuration()
        guard checkSeries == nil || !listSeries else {
            throw ProfileError(message: "--check und --series nicht zusammen angeben.")
        }
        return CLIOptions(profile: profile, configuration: configuration, showAll: showAll, usesStore: usesStore,
                          storePath: storePath, checkSeries: checkSeries, listSeries: listSeries,
                          hasExplicitRange: hasExplicitRange)
    }
}
