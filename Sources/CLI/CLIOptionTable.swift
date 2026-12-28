import EulerZiegelCore
import Foundation

/// Eine Option der CLI, wie sie Hilfe und zsh-Vervollständigung beschreiben.
struct CLIOption {
    /// Abschnitt der Hilfe; die Reihenfolge der Fälle ist die Reihenfolge in `--help`.
    enum Group: CaseIterable {
        case search, run, store, addOns, output

        var title: String {
            switch self {
            case .search: "Suchweg"
            case .run: "Lauf"
            case .store: "Datenbank"
            case .addOns: "Add-ons"
            case .output: "Ausgabe"
            }
        }
    }

    /// Vorschläge der Vervollständigung für den Wert.
    enum Completion {
        /// Freie Eingabe mit Hinweis, z. B. „Zahl“.
        case free(String)
        /// Feste Werte, z. B. `on off`.
        case values([String])
        /// Feste Werte mit Beschreibung, z. B. Prioritäten.
        case described([(value: String, title: String)])
        /// Dateien mit Muster, z. B. `*.json`.
        case files(String)
    }

    let name: String
    /// Kurzform, z. B. `-q`.
    var short: String? = nil
    /// Platzhalter des Werts in der Hilfe, z. B. `<Datei.json>`; nil ohne Wert.
    var argument: String? = nil
    /// Ob der Wert entfallen darf, z. B. `--store` ohne Pfad.
    var optionalArgument = false
    /// Kurzbeschreibung, eine Zeile.
    let summary: String
    let group: Group
    var completion: Completion? = nil
    /// Darf mehrfach stehen, z. B. `--option`.
    var repeatable = false
    /// Steht allein und beendet die CLI sofort, z. B. `--help`.
    var standalone = false
}

/// Einzige Beschreibung der CLI-Optionen für `--help` und `--completion zsh`.
///
/// Das Einlesen (`CLIOptions.parse`) prüft unbekannte Optionen gegen diese Tabelle. Add-on-Optionen
/// kommen aus `AddOnCatalog`, Werte von Verfahren, Ausführungsarten, Achsen und Prioritäten aus dem Core.
enum CLIOptionTable {
    /// Breite, auf die die Hilfe passt.
    static let width = 80

    static var all: [CLIOption] {
        let algorithms = EulerCore.Algorithm.allCases.map(\.rawValue)
        let modes = EulerCore.Mode.allCases.map(\.rawValue)
        let priorities = EulerCore.Priority.allCases.map { (value: $0.rawValue, title: $0.title) }
        var axes: [String] = []
        for axis in EulerCore.Path.all.flatMap(\.options) {
            for value in axis.values where !axes.contains("\(axis.key)=\(value)") { axes.append("\(axis.key)=\(value)") }
        }
        let series = CLIOption.Completion.free("Reihe (id oder Name)")
        var options: [CLIOption] = [
            .init(name: "--algo", argument: "<Algorithmus>", summary: algorithms.joined(separator: ", "),
                  group: .search, completion: .values(algorithms)),
            .init(name: "--mode", argument: "<Art>", summary: "Ausführungsart (" + modes.joined(separator: ", ") + ")",
                  group: .search, completion: .values(modes)),
            .init(name: "--option", argument: "<Achse>=<Wert>", summary: "Option des Suchwegs, mehrfach",
                  group: .search, completion: .values(axes), repeatable: true),
            .init(name: "--min-edge", argument: "<Zahl>", summary: "kleinste Kante c, eigene Reihe",
                  group: .search, completion: .free("Zahl")),
            .init(name: "--profile", argument: "<Datei.json>", summary: "Laufprofil laden",
                  group: .search, completion: .files("*.json")),
            .init(name: "--name", argument: "<Text>", summary: "Profilname des Laufs",
                  group: .search, completion: .free("Profilname")),

            .init(name: "--ranges", argument: "<von>-<bis>,…", summary: "Bereiche der größten Kante a",
                  group: .run, completion: .free("Bereiche, z. B. 1-1000000")),
            .init(name: "--workers", argument: "<Zahl>", summary: "Workerzahl", group: .run, completion: .free("Zahl")),
            .init(name: "--range-size", argument: "<Zahl>", summary: "Paketgröße", group: .run, completion: .free("Zahl")),
            .init(name: "--tune", summary: "Worker und Paketgröße abstimmen", group: .run),
            .init(name: "--priority", argument: "<Stufe>", summary: priorities.map(\.value).joined(separator: ", "),
                  group: .run, completion: .described(priorities)),
            .init(name: "--time-limit", argument: "<Dauer>", summary: "Zeitbudget, z. B. 90m, 1h30m",
                  group: .run, completion: .free("Dauer")),

            .init(name: "--store", argument: "<Datei.sqlite>", optionalArgument: true,
                  summary: "Datenbank, ohne Pfad die zentrale", group: .store, completion: .files("*.sqlite")),
            .init(name: "--continue", argument: "<Reihe>", summary: "Reihe fortsetzen", group: .store, completion: series),
            .init(name: "--check", argument: "<Reihe>", summary: "Reihe nachrechnen und vergleichen",
                  group: .store, completion: series),
            .init(name: "--recheck", summary: "mit --check auch Bestandenes prüfen", group: .store),
            .init(name: "--series", summary: "Reihen auflisten", group: .store),
            .init(name: "--gaps", argument: "<Reihe>", summary: "Lücken einer Reihe", group: .store, completion: series),
            .init(name: "--stats", argument: "<Reihe>", optionalArgument: true,
                  summary: "Bestand und Zählreihe", group: .store, completion: .free("Reihe, leer für alle")),
            .init(name: "--backup", argument: "<Datei.sqlite>", summary: "Datenbank sichern",
                  group: .store, completion: .files("*.sqlite")),
            .init(name: "--external", argument: "<Reihe>", summary: "mit Liste abgleichen (--list, --source)",
                  group: .store, completion: series),
            .init(name: "--export", argument: "<Reihe>", summary: "Testreferenz schreiben (--list)",
                  group: .store, completion: series),
            .init(name: "--list", argument: "<Datei>", summary: "Ziegelliste für --external, --export",
                  group: .store, completion: .files("*")),
            .init(name: "--source", argument: "<Text>", summary: "Quelle der Liste", group: .store, completion: .free("Quelle")),
            .init(name: "--as-of", argument: "<Text>", summary: "Stand der Liste", group: .store, completion: .free("Stand")),

            .init(name: "--add-ons", argument: "on|off", summary: "alle Add-ons", group: .addOns, completion: .values(["on", "off"])),
        ]
        for descriptor in AddOnCatalog.all {
            switch descriptor.kind {
            case .toggle:
                options.append(.init(name: descriptor.cliOption, argument: descriptor.cliValueHint, summary: descriptor.guiLabel,
                                     group: .addOns, completion: .values(["on", "off"])))
            case .count:
                options.append(.init(name: descriptor.cliOption, argument: "<Zahl>", summary: descriptor.guiLabel,
                                     group: .addOns, completion: .free("Zahl")))
            }
        }
        options += [
            .init(name: "--quiet", short: "-q", summary: "nur Ergebnis, Ziegelzahl, Dauer, Fehler", group: .output),
            .init(name: "--verbose", short: "-v", summary: "ausführlich (Einstellungen, Zeiten, Prüfspalten)", group: .output),
            .init(name: "--tsv", summary: "Tabellen und Endzeile für Skripte (Tabulator)", group: .output),
            .init(name: "--all", summary: "alle Ziegel ausgeben", group: .output),
            .init(name: "--capabilities", summary: "Suchwege, Achsen und Add-ons", group: .output, standalone: true),
            .init(name: "--completion", argument: "zsh", summary: "zsh-Vervollständigung ausgeben",
                  group: .output, completion: .values(["zsh"]), standalone: true),
            .init(name: "--manpage", summary: "Manpage ausgeben (man(7))", group: .output, standalone: true),
            .init(name: "--install", summary: "Befehlszeile einrichten (Link, Manpage, Vervollständigung)",
                  group: .output, standalone: true),
            .init(name: "--uninstall", summary: "Befehlszeile entfernen", group: .output, standalone: true),
            .init(name: "--version", summary: "Version", group: .output, standalone: true),
            .init(name: "--help", summary: "diese Hilfe", group: .output, standalone: true),
        ]
        return options
    }

    /// Option zum Namen oder zur Kurzform; nil für unbekannte Optionen.
    static func option(named name: String) -> CLIOption? {
        all.first { $0.name == name || $0.short == name }
    }

    /// Alle Namen und Kurzformen, für die Prüfung unbekannter Argumente.
    static var names: Set<String> {
        Set(all.flatMap { [$0.name] + ($0.short.map { [$0] } ?? []) })
    }

    /// Hilfe in Gruppen, eine Zeile je Option, höchstens `width` Spalten.
    static var help: String {
        let options = all
        let columns = options.map(signature).map(\.count).max() ?? 0
        var lines = ["Verwendung: eulerziegel [Optionen]"]
        for group in CLIOption.Group.allCases {
            lines.append("")
            lines.append(group.title + ":")
            for option in options where option.group == group {
                let signature = signature(option)
                let padding = String(repeating: " ", count: columns - signature.count + 2)
                lines.append(truncated("  " + signature + padding + option.summary))
            }
        }
        lines += ["",
                  "Pause: Ctrl-Z oder kill -USR1 <pid> · Fortsetzen: fg oder kill -USR2 <pid>",
                  "Stop: Ctrl-C · Bedienung im Einzelnen: README, Abschnitt CLI"]
        return lines.joined(separator: "\n") + "\n"
    }

    /// Name mit Platzhalter, z. B. `--store [<Datei.sqlite>]` oder `-q, --quiet`.
    private static func signature(_ option: CLIOption) -> String {
        let name = option.short.map { "\($0), \(option.name)" } ?? option.name
        guard let argument = option.argument else { return name }
        return name + (option.optionalArgument ? " [\(argument)]" : " \(argument)")
    }

    /// Kürzt eine Zeile auf `width` Zeichen mit „…“.
    private static func truncated(_ line: String) -> String {
        line.count <= width ? line : String(line.prefix(width - 1)) + "…"
    }
}
