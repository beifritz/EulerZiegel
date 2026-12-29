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
    /// Ausführliche Beschreibung für die Manpage (Standardwerte, Regeln); nil, wenn `summary` genügt.
    var details: String? = nil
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
        let defaultPath = "\(EulerCore.Configuration.defaultAlgorithm.rawValue)/\(EulerCore.Configuration.defaultMode.rawValue)"
        let defaultRanges = CLIOptions.defaultRanges.map { "\($0.start)-\($0.end)" }.joined(separator: ",")
        let storeRule = "Reihe als id oder Name wie in --series."
        var options: [CLIOption] = [
            .init(name: "--algo", argument: "<Algorithmus>", summary: algorithms.joined(separator: ", "), details: "Algorithmus des Suchwegs, Standard \(defaultPath). Alle Suchwege melden nur primitive Ziegel; Suchwege, Optionsachsen und Standards zeigt --capabilities.",
                  group: .search, completion: .values(algorithms)),
            .init(name: "--mode", argument: "<Art>", summary: "Ausführungsart (" + modes.joined(separator: ", ") + ")", details: "Ohne --mode gilt der bevorzugte Weg des Verfahrens.",
                  group: .search, completion: .values(modes)),
            .init(name: "--option", argument: "<Achse>=<Wert>", summary: "Option des Suchwegs, mehrfach", details: "Achsen und Werte zeigt --capabilities, unbekannte Achsen sind ein Fehler. Optionen ändern nie die gefundenen Ziegel, nur den Weg dorthin; jeder Optionswert bildet trotzdem eine eigene Reihe.",
                  group: .search, completion: .values(axes), repeatable: true),
            .init(name: "--min-edge", argument: "<Zahl>", summary: "kleinste Kante c, eigene Reihe", details: "Standard 1. Ein Wert L über 1 bildet eine eigene Reihe; wegen c ≥ √(2a+1) betrifft er nur a ≤ (L²−1)/2.",
                  group: .search, completion: .free("Zahl")),
            .init(name: "--profile", argument: "<Datei.json>", summary: "Laufprofil laden", details: "JSON-Profil (docs/Profilformat.md); weitere Optionen überschreiben es für diesen Lauf. Relative Pfade gelten ab dem Arbeitsverzeichnis.",
                  group: .search, completion: .files("*.json")),
            .init(name: "--name", argument: "<Text>", summary: "Profilname des Laufs", details: "Name, unter dem der Lauf in der Datenbank steht; ohne Angabe „Standard“, der Name aus --profile oder bei --continue der des jüngsten Suchlaufs der Reihe.",
                  group: .search, completion: .free("Profilname")),

            .init(name: "--ranges", argument: "<von>-<bis>,…", summary: "Bereiche der größten Kante a", details: "Standard \(defaultRanges). Aufsteigend und ohne Überlappung; 500 steht für 500-500. Zahlen im regionalen Format, z. B. 1.000.",
                  group: .run, completion: .free("Bereiche, z. B. 1-1000000")),
            .init(name: "--workers", argument: "<Zahl>", summary: "Workerzahl", details: "Standard \(EulerCore.Configuration.defaultWorkers.formatted()).", group: .run, completion: .free("Zahl")),
            .init(name: "--range-size", argument: "<Zahl>", summary: "Paketgröße", details: "Kanten je Paket, Standard \(EulerCore.Configuration.defaultRangeSize.formatted()).", group: .run, completion: .free("Zahl")),
            .init(name: "--tune", summary: "Worker und Paketgröße abstimmen", details: "Schlägt Workerzahl und Paketgröße aus Bereichen und Prozessorkernen vor; ausdrückliche Werte haben Vorrang. Mit --check nur zusammen mit --ranges.", group: .run),
            .init(name: "--priority", argument: "<Stufe>", summary: priorities.map(\.value).joined(separator: ", "), details: "foreground (Standard), alongside lässt etwa einem Xcode-Build Vorrang, idle rechnet nur auf den Effizienzkernen und bei freiem Rechner, deutlich langsamer.",
                  group: .run, completion: .described(priorities)),
            .init(name: "--time-limit", argument: "<Dauer>", summary: "Zeitbudget, z. B. 90m, 1h30m", details: "Aktive Laufzeit eines Such- oder Prüflaufs, z. B. 90m, 8h, 1h30m oder Sekunden ohne Einheit; Pausen zählen nicht. Danach endet der Lauf wie mit Ctrl-C mit Exitcode 3.",
                  group: .run, completion: .free("Dauer")),

            .init(name: "--store", argument: "<Datei.sqlite>", optionalArgument: true,
                  summary: "Datenbank, ohne Pfad aus EULERZIEGEL_STORE", details: "Legt Funde und Abdeckung je abgeschlossenem Bereich ab und rechnet nur fehlende Bereiche. Ohne Pfad gilt EULERZIEGEL_STORE; fehlt die Variable, bricht die CLI mit einem Hinweis ab.", group: .store, completion: .files("*.sqlite")),
            .init(name: "--continue", argument: "<Reihe>", summary: "Reihe fortsetzen", details: "Suchweg, Optionen und kleinste Kante kommen aus der Reihe, Bereiche und Ausführung aus den Argumenten; ohne --ranges bis zur größten gesicherten Kante. Gerechnet werden nur Lücken. --algo, --mode, --option, --min-edge und --profile sind unzulässig. \(storeRule)", group: .store, completion: series),
            .init(name: "--check", argument: "<Reihe>", summary: "Reihe nachrechnen und vergleichen", details: "Das Verfahren aus --algo, --mode und --option rechnet die Abdeckung nach und vergleicht je Paket; geprüft werden Kanten ohne bestandene Prüfung dieses Verfahrens. --ranges schneidet zu. Exitcode 1 bei Abweichung. \(storeRule)",
                  group: .store, completion: series),
            .init(name: "--recheck", summary: "mit --check auch Bestandenes prüfen", details: "Prüft die ganze Abdeckung erneut, etwa als Wiederholungsmessung.", group: .store),
            .init(name: "--series", summary: "Reihen auflisten", details: "Je Reihe größte Kante, Abdeckung, Lücken, Ziegel, geprüfte und abweichende Kanten; -v zeigt die Prüfstufen.", group: .store),
            .init(name: "--gaps", argument: "<Reihe>", summary: "Lücken einer Reihe", details: "Lücken bis zur größten gesicherten Kante in einer Zeile im Format von --ranges. \(storeRule)", group: .store, completion: series),
            .init(name: "--stats", argument: "<Reihe>", optionalArgument: true,
                  summary: "Bestand und Zählreihe", details: "Bestand der Datenbank und Zählreihe: Anzahl primitiver Ziegel mit a ≤ X bis zur lückenlosen Grenze, für eine Reihe oder ohne Angabe für alle Ziegel.", group: .store, completion: .free("Reihe, leer für alle")),
            .init(name: "--backup", argument: "<Datei.sqlite>", summary: "Datenbank sichern", details: "Geprüfte Kopie über die Online-Sicherung von SQLite, auch während eines Laufs; eine vorhandene Datei bleibt unverändert.",
                  group: .store, completion: .files("*.sqlite")),
            .init(name: "--external", argument: "<Reihe>", summary: "mit Liste abgleichen (--list, --source)", details: "Vergleicht die abgedeckten Kanten einer Reihe mit einer lokalen Ziegelliste (eine Zeile je Ziegel, drei Kanten, # für Kommentare); die Liste gilt bis zu ihrer größten Kante oder für --ranges. Exitcode 1 bei Abweichung.",
                  group: .store, completion: series),
            .init(name: "--export", argument: "<Reihe>", summary: "Testreferenz schreiben (--list)", details: "Schreibt die Ziegel einer Reihe oder von --ranges als Liste mit Kopf, wenn jede Kante mindestens unabhängig bestätigt ist.",
                  group: .store, completion: series),
            .init(name: "--list", argument: "<Datei>", summary: "Ziegelliste für --external, --export",
                  group: .store, completion: .files("*")),
            .init(name: "--source", argument: "<Text>", summary: "Quelle der Liste", group: .store, completion: .free("Quelle")),
            .init(name: "--as-of", argument: "<Text>", summary: "Stand der Liste", group: .store, completion: .free("Stand")),

            .init(name: "--add-ons", argument: "on|off", summary: "alle Add-ons",
                  details: "off schaltet alle Add-ons ab, die Einzelwerte bleiben erhalten.", group: .addOns, completion: .values(["on", "off"])),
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
            .init(name: "--quiet", short: "-q", summary: "nur Ergebnis, Ziegelzahl, Dauer, Fehler", details: "Nur eine Ausgabestufe je Aufruf.", group: .output),
            .init(name: "--verbose", short: "-v", summary: "ausführlich (Einstellungen, Zeiten, Prüfspalten)", group: .output),
            .init(name: "--tsv", summary: "Tabellen und Endzeile für Skripte (Tabulator)", details: "Tabellen (--series, --stats, --capabilities) und die Endzeile eines Suchlaufs mit Kopfzeile aus Schlüsseln, Tabulator, Dezimalpunkt und Dauern in Sekunden; Begleittext entfällt wie bei -q. Prüfläufe und eine bereits vollständige Reihe melden sich weiter als Text.", group: .output),
            .init(name: "--all", summary: "alle Ziegel ausgeben", details: "Ohne --all ab mehr als \(2 * CLIOptions.briefBrickEnds) Ziegeln nur die ersten und letzten \(CLIOptions.briefBrickEnds).", group: .output),
            .init(name: "--capabilities", summary: "Suchwege, Achsen und Add-ons", group: .output, standalone: true),
            .init(name: "--completion", argument: "zsh", summary: "zsh-Vervollständigung ausgeben",
                  group: .output, completion: .values(["zsh"]), standalone: true),
            .init(name: "--manpage", summary: "Manpage anzeigen; umgeleitet als Quelltext man(7)", group: .output, standalone: true),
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
                  "Stop: Ctrl-C · Bedienung im Einzelnen: man eulerziegel"]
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
