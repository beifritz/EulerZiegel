import EulerZiegelCore
import Foundation

/// Verarbeitet entweder einzelne Suchargumente oder ein gespeichertes Profil.
struct CLIOptions {
    let profile: RunProfile
    let configuration: EulerCore.Configuration
    let showAll: Bool
    /// Menge und Form der Ausgabe (`-q`, `-v`, `--tsv`).
    var output = CLIOutputStyle()
    /// Ob eine Ergebnisablage benutzt wird (`--store`, `--check`, `--series`); sonst keine Datenbank.
    var usesStore = false
    /// Eigener Pfad der Ablage (`--store <Datei>`); nil bedeutet die Datenbank aus `EULERZIEGEL_STORE`.
    var storePath: String? = nil
    /// Zu prüfende Reihe (`--check <id|Name>`); die Suchargumente beschreiben dann das Prüfverfahren.
    var checkSeries: String? = nil
    /// Nur die Reihen der Ablage auflisten (`--series`).
    var listSeries = false
    /// Nur die Ablage in diese Datei sichern (`--backup <Datei>`).
    var backupPath: String? = nil
    /// Nur die Lücken dieser Reihe auflisten (`--gaps <id|Name>`).
    var gapsSeries: String? = nil
    /// Abgleich einer Reihe mit einer veröffentlichten Liste (`--external`).
    struct ExternalComparison: Equatable {
        /// Reihe (id oder Name).
        let series: String
        /// Ziegelliste (`--list <Datei>`, Format `BrickList`).
        let listPath: String
        /// Quelle (`--source <Text>`).
        let source: String
        /// Stand der Liste (`--as-of <Text>`); nil nimmt das Änderungsdatum der Datei.
        let asOf: String?
    }

    /// Nur eine Reihe mit einer Liste abgleichen (`--external <id|Name> --list … --source …`).
    var external: ExternalComparison? = nil
    /// Nur eine Testreferenz schreiben (`--export <id|Name> --list <Datei>`): Reihe und Zieldatei.
    var export: (series: String, listPath: String)? = nil
    /// Ziel von `--stats`: eine Reihe oder ohne Wert alle Ziegel der Ablage.
    enum StatsTarget: Equatable {
        case all
        case series(String)
    }

    /// Bestand und Zählreihe ausgeben (`--stats [<id|Name>]`).
    var stats: StatsTarget? = nil
    /// Suchlauf auf einer bestehenden Reihe (`--continue <id|Name>`); Grundprofil aus der Datenbank.
    var continueSeries: String? = nil
    /// Mit `--check` auch bereits bestandene Bereiche erneut prüfen (`--recheck`), z. B. für Wiederholungsmessungen.
    var recheck = false
    /// Ob Bereiche größter Kanten ausdrücklich gewählt sind (`--ranges` oder Profil);
    /// sonst prüft `--check` alle abgelegten Bereiche.
    var hasExplicitRange = false
    /// Ob Worker und Paketgröße mit `--tune` vorgeschlagen wurden.
    var tuned = false
    /// Ob `--workers` bzw. `--range-size` ausdrücklich angegeben sind; sie haben Vorrang vor `--tune`.
    var workersGiven = false
    var rangeSizeGiven = false
    /// Ob `--name` angegeben ist; dann behält `--continue` diesen Profilnamen.
    var nameGiven = false

    /// Ziegel am Anfang und am Ende der gekürzten Ziegelliste ohne `--all`.
    static let briefBrickEnds = 5

    /// Bereiche ohne `--ranges` und ohne Profil.
    static let defaultRanges = [RunProfile.EdgeRange(start: 1, end: 100)]

    /// Liest CLI-Argumente und lädt bei Bedarf das Profil.
    /// - Parameters:
    ///   - arguments: Argumente ohne Programmnamen.
    ///   - processors: Kerne für `--tune`; nil wählt sie nach der Priorität (`PackageTuning.processors(for:)`).
    /// - Returns: Validierte Such- und Ausgabeoptionen.
    /// - Throws: Ein Argument-, Datei- oder Profilfehler.
    static func parse(_ arguments: [String],
                      processors: Int? = nil) throws -> CLIOptions {
        var profile = RunProfile()
        profile.run.ranges = defaultRanges
        var profilePath: String?
        var hasSearchArguments = false
        var showAll = false
        var usesStore = false
        var storeGiven = false
        var storePath: String?
        var checkSeries: String?
        var listSeries = false
        var backupPath: String?
        var gapsSeries: String?
        var externalSeries: String?
        var externalList: String?
        var externalSource: String?
        var externalAsOf: String?
        var exportSeries: String?
        var stats: StatsTarget?
        var recheck = false
        var hasExplicitRange = false
        var tune = false
        var workersGiven = false
        var rangeSizeGiven = false
        var addOnsOverride: Bool?
        var continueSeries: String?
        // Angaben zum Grundprofil (Suchweg, Optionen, kleinste Kante); mit --continue unzulässig.
        var pathGiven = false
        // Ausführungsparameter: gilt auch zusammen mit --profile.
        var priorityOverride: EulerCore.Priority?
        var timeLimitOverride: Int?
        var nameOverride: String?
        var modeGiven = false
        // Einzelne Add-ons aus dem Katalog; werden nach dem Laden eines Profils angewandt.
        var addOnOverrides: [(inout RunProfile.AddOns) -> Void] = []
        var index = 0
        let known = CLIOptionTable.names
        var output = CLIOutputStyle()
        var levelGiven = false

        while index < arguments.count {
            let argument = arguments[index]
            guard known.contains(argument) else {
                throw ProfileError(message: argument.hasPrefix("-") ? "Unbekannte Option: \(argument)"
                                                                    : "Unerwartetes Argument: \(argument)")
            }
            if ["-q", "--quiet", "-v", "--verbose"].contains(argument) {
                guard !levelGiven else { throw ProfileError(message: "-q und -v nur einmal und nicht zusammen angeben.") }
                levelGiven = true
                output.level = argument == "-q" || argument == "--quiet" ? .quiet : .verbose
                index += 1
                continue
            }
            if argument == "--tsv" {
                output.tsv = true
                index += 1
                continue
            }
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
            // `--store` ohne Pfad (Ende oder folgende Option `-…`) meint die Datenbank aus `EULERZIEGEL_STORE`.
            if argument == "--store" {
                guard !storeGiven else { throw ProfileError(message: "--store nur einmal angeben.") }
                storeGiven = true
                usesStore = true
                if index + 1 < arguments.count, !arguments[index + 1].hasPrefix("-") {
                    guard !arguments[index + 1].isEmpty else { throw ProfileError(message: "Datenbankpfad ist leer.") }
                    storePath = arguments[index + 1]
                    index += 2
                } else {
                    index += 1
                }
                continue
            }
            // `--stats` ohne Reihe (Ende oder folgende Option `-…`) zählt alle Ziegel der Ablage.
            if argument == "--stats" {
                guard stats == nil else { throw ProfileError(message: "--stats nur einmal angeben.") }
                usesStore = true
                if index + 1 < arguments.count, !arguments[index + 1].hasPrefix("-") {
                    guard !arguments[index + 1].isEmpty else { throw ProfileError(message: "Reihe für --stats ist leer.") }
                    stats = .series(arguments[index + 1])
                    index += 2
                } else {
                    stats = .all
                    index += 1
                }
                continue
            }
            guard index + 1 < arguments.count else {
                throw ProfileError(message: "Wert für '\(argument)' fehlt.")
            }
            let value = arguments[index + 1]
            switch argument {
            case "--name":
                guard nameOverride == nil, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw ProfileError(message: "Genau einen nicht leeren Profilnamen für --name angeben.")
                }
                nameOverride = value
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
                case "--min-edge": profile.search.minEdge = number; pathGiven = true
                case "--workers": profile.run.workers = number; workersGiven = true
                default: profile.run.rangeSize = number; rangeSizeGiven = true
                }
                hasSearchArguments = true
            case "--continue":
                guard continueSeries == nil, !value.isEmpty else {
                    throw ProfileError(message: "Genau eine Reihe für --continue angeben (id oder Name).")
                }
                continueSeries = value
                usesStore = true
            case "--time-limit":
                timeLimitOverride = try TimeBudget.Format().parseStrategy.parse(value)
            case "--gaps":
                guard gapsSeries == nil, !value.isEmpty else {
                    throw ProfileError(message: "Genau eine Reihe für --gaps angeben (id oder Name).")
                }
                gapsSeries = value
                usesStore = true
            case "--external", "--list", "--source", "--as-of", "--export":
                guard !value.trimmingCharacters(in: .whitespaces).isEmpty else {
                    throw ProfileError(message: "Wert für \(argument) ist leer.")
                }
                switch argument {
                case "--external": externalSeries = value; usesStore = true
                case "--export": exportSeries = value; usesStore = true
                case "--list": externalList = value
                case "--source": externalSource = value
                default: externalAsOf = value
                }
            case "--backup":
                guard backupPath == nil, !value.isEmpty else {
                    throw ProfileError(message: "Genau eine Sicherungsdatei für --backup angeben.")
                }
                backupPath = value
                usesStore = true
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
                pathGiven = true
                hasSearchArguments = true
            case "--mode":
                guard let mode = EulerCore.Mode(rawValue: value) else {
                    throw ProfileError(message: "Modus muss einer von \(EulerCore.Mode.allCases.map(\.rawValue).joined(separator: ", ")) sein.")
                }
                profile.search.mode = mode
                modeGiven = true
                pathGiven = true
                hasSearchArguments = true
            case "--option":
                let parts = value.split(separator: "=", maxSplits: 1).map(String.init)
                guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
                    throw ProfileError(message: "'--option' erwartet <Achse>=<Wert>, z. B. parity=on.")
                }
                profile.search.options[parts[0]] = parts[1]
                pathGiven = true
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

        if continueSeries != nil {
            guard !pathGiven, profilePath == nil else {
                throw ProfileError(message: "--continue übernimmt Suchweg, Optionen und kleinste Kante aus der Datenbank; "
                                   + "--algo, --mode, --option, --min-edge und --profile nicht zusätzlich angeben.")
            }
            guard checkSeries == nil, !listSeries else {
                throw ProfileError(message: "--continue nicht zusammen mit --check oder --series angeben.")
            }
        }
        if let profilePath {
            guard !hasSearchArguments else {
                throw ProfileError(
                    message:
                        "--profile kann nicht mit Suchargumenten kombiniert werden (Ausgabe- und Add-on-Optionen sind erlaubt)."
                )
            }
            // Instruments startet die CLI mit wechselndem Arbeitsverzeichnis.
            let profileURL: URL
            if profilePath == "@executable_path/Profiling.json", let executable = Bundle.main.executableURL {
                profileURL = executable.deletingLastPathComponent().appendingPathComponent("Profiling.json")
            } else {
                profileURL = URL(fileURLWithPath: profilePath)
            }
            profile = try RunProfileStore.load(from: profileURL)
            hasExplicitRange = true
        }
        if let addOnsOverride { profile.addOns.enabled = addOnsOverride }
        if let nameOverride { profile.name = nameOverride }
        if let priorityOverride { profile.run.priority = priorityOverride }
        if let timeLimitOverride { profile.run.timeLimit = timeLimitOverride }
        for override in addOnOverrides { override(&profile.addOns) }
        // Mit --continue steht der Suchweg erst nach dem Lesen der Reihe fest; Vorschlag dort.
        if tune, continueSeries == nil {
            // Ohne --ranges prüft --check die abgelegten Bereiche; die kennt der Vorschlag nicht.
            guard checkSeries == nil || hasExplicitRange else {
                throw ProfileError(message: "--tune mit --check nur zusammen mit --ranges angeben.")
            }
            let given = profile.run
            profile.suggestParallelism(processors: processors ?? PackageTuning.processors(for: profile.run.priority))
            // Ausdrücklich angegebene Werte haben Vorrang.
            if workersGiven { profile.run.workers = given.workers }
            if rangeSizeGiven { profile.run.rangeSize = given.rangeSize }
        }
        let configuration = try profile.configuration()
        guard checkSeries == nil || !listSeries else {
            throw ProfileError(message: "--check und --series nicht zusammen angeben.")
        }
        guard backupPath == nil || (checkSeries == nil && !listSeries && continueSeries == nil && gapsSeries == nil) else {
            throw ProfileError(message: "--backup nur zusammen mit --store angeben, nicht mit --check, --series, --continue oder --gaps.")
        }
        guard gapsSeries == nil || (checkSeries == nil && !listSeries && continueSeries == nil) else {
            throw ProfileError(message: "--gaps nur zusammen mit --store angeben, nicht mit --check, --series oder --continue.")
        }
        guard stats == nil || (checkSeries == nil && !listSeries && continueSeries == nil && gapsSeries == nil
                                     && backupPath == nil) else {
            throw ProfileError(message: "--stats nur zusammen mit --store angeben, nicht mit --check, --series, --continue, --gaps oder --backup.")
        }
        guard timeLimitOverride == nil || (!listSeries && gapsSeries == nil && backupPath == nil && stats == nil) else {
            throw ProfileError(message: "--time-limit gilt nur für Such- und Prüfläufe, nicht mit --series, --gaps, --stats oder --backup.")
        }
        var external: ExternalComparison?
        var export: (series: String, listPath: String)?
        let otherCommand = checkSeries != nil || listSeries || continueSeries != nil || gapsSeries != nil || backupPath != nil
            || stats != nil || timeLimitOverride != nil
        if let series = exportSeries {
            guard let list = externalList, externalSeries == nil, externalSource == nil, externalAsOf == nil, !otherCommand else {
                throw ProfileError(message: "--export braucht --list <Datei> und gilt nur zusammen mit --store und --ranges.")
            }
            export = (series, list)
        } else if let series = externalSeries {
            guard let list = externalList, let source = externalSource else {
                throw ProfileError(message: "--external braucht --list <Datei> und --source <Text>.")
            }
            guard !otherCommand else {
                throw ProfileError(message: "--external nur zusammen mit --store, --list, --source, --as-of und --ranges angeben.")
            }
            external = ExternalComparison(series: series, listPath: list, source: source, asOf: externalAsOf)
        } else if externalList != nil || externalSource != nil || externalAsOf != nil {
            throw ProfileError(message: "--list nur zusammen mit --external oder --export, --source und --as-of nur mit --external angeben.")
        }
        guard !recheck || checkSeries != nil else {
            throw ProfileError(message: "--recheck nur zusammen mit --check angeben.")
        }
        return CLIOptions(profile: profile, configuration: configuration, showAll: showAll, output: output, usesStore: usesStore,
                          storePath: storePath, checkSeries: checkSeries, listSeries: listSeries, backupPath: backupPath,
                          gapsSeries: gapsSeries, external: external, export: export, stats: stats,
                          continueSeries: continueSeries, recheck: recheck,
                          hasExplicitRange: hasExplicitRange, tuned: tune,
                          workersGiven: workersGiven, rangeSizeGiven: rangeSizeGiven,
                          nameGiven: nameOverride != nil)
    }
}

extension CLIOptions {
    /// Übernimmt das Grundprofil einer bestehenden Reihe für `--continue`.
    ///
    /// Suchweg, Optionen und kleinste Kante kommen aus der Datenbank. Ohne `--ranges` gilt die
    /// Reihe bis zu ihrer größten gesicherten Kante; die Datenbank rechnet nur die Lücken.
    /// Ohne `--name` gilt der Profilname des jüngsten Suchlaufs der Reihe.
    /// - Parameters:
    ///   - series: Reihe aus der Datenbank.
    ///   - profileName: Profilname des jüngsten Suchlaufs der Reihe; nil behält den bisherigen.
    ///   - processors: Kerne für `--tune`; nil wählt sie nach der Priorität (`PackageTuning.processors(for:)`).
    /// - Returns: Optionen mit dem Grundprofil der Reihe.
    /// - Throws: ProfileError bei unbekanntem Suchweg, ungültigen Bereichen oder einer Reihe,
    ///   deren Optionen der heutige Core anders vervollständigt.
    func continuing(_ series: SQLiteStore.Series, profileName: String? = nil,
                    processors: Int? = nil) throws -> CLIOptions {
        var ranges: [RunProfile.EdgeRange]?
        if !hasExplicitRange {
            guard let upperEdge = series.upperEdge else {
                throw ProfileError(message: "Reihe \(series.name) hat noch keine Bereiche; --ranges angeben.")
            }
            ranges = [.init(start: series.lowerEdge, end: upperEdge)]
        }
        var profile = profile
        if !nameGiven, let profileName { profile.name = profileName }
        try profile.continueSeries(path: series.path, options: series.options, minEdge: series.lowerEdge,
                                   series: series.name, ranges: ranges)
        if tuned {
            let given = profile.run
            profile.suggestParallelism(processors: processors ?? PackageTuning.processors(for: profile.run.priority))
            if workersGiven { profile.run.workers = given.workers }
            if rangeSizeGiven { profile.run.rangeSize = given.rangeSize }
        }
        let configuration = try profile.configuration()
        return CLIOptions(profile: profile, configuration: configuration, showAll: showAll, output: output,
                          usesStore: true, storePath: storePath, continueSeries: continueSeries,
                          hasExplicitRange: hasExplicitRange, tuned: tuned,
                          workersGiven: workersGiven, rangeSizeGiven: rangeSizeGiven, nameGiven: nameGiven)
    }
}
