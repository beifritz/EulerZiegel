import EulerZiegelCore
import Foundation

/// Erzeugt die zsh-Vervollständigung (`--completion zsh`) aus denselben Quellen wie Einlesen
/// und Hilfe: Verfahren, Modi, Optionsachsen der Suchwege, Prioritäten und Add-on-Katalog.
enum ZshCompletion {
    /// Vollständiges Skript für `fpath` (Datei `_eulerziegel`) oder zum Einlesen mit `source`.
    static var script: String {
        let specs = specifications.map { "    \(quoted($0))" }.joined(separator: " \\\n")
        return """
            #compdef eulerziegel
            # Erzeugt mit: eulerziegel --completion zsh

            _eulerziegel() {
              _arguments -s \\
            \(specs)
            }

            # Als Datei in fpath lädt compinit die Funktion; mit `source` wird sie hier registriert.
            if [[ ${zsh_eval_context[-1]} == loadautofunc ]]; then
              _eulerziegel "$@"
            else
              compdef _eulerziegel eulerziegel
            fi

            """
    }

    /// Eine `_arguments`-Angabe je Option. Beschreibungen ohne `:`, `[` und `]`.
    static var specifications: [String] {
        let algorithms = EulerCore.Algorithm.allCases.map(\.rawValue).joined(separator: " ")
        let modes = EulerCore.Mode.allCases.map(\.rawValue).joined(separator: " ")
        let priorities = EulerCore.Priority.allCases
            .map { "\($0.rawValue)\\:\($0.title.replacingOccurrences(of: " ", with: "\\ "))" }
            .joined(separator: " ")
        var axes: [String] = []
        for axis in EulerCore.Path.all.flatMap(\.options) {
            for value in axis.values where !axes.contains("\(axis.key)=\(value)") { axes.append("\(axis.key)=\(value)") }
        }
        var specs = [
            "(- *)--help[Hilfe anzeigen]",
            "(- *)--version[Version anzeigen]",
            "(- *)--capabilities[Fähigkeiten je Suchweg]",
            "(- *)--completion[Vervollständigung ausgeben]:Shell:(zsh)",
            "--profile[JSON-Profil laden]:Profil:_files -g '*.json'",
            "--name[Profilname des Laufs]:Profilname:",
            "--algo[Algorithmus]:Algorithmus:(\(algorithms))",
            "--mode[Ausführungsart]:Ausführungsart:(\(modes))",
            "*--option[Option des Suchwegs]:Achse=Wert:(\(axes.joined(separator: " ")))",
            "--ranges[Bereiche der größten Kante a]:Bereiche, z. B. 1-1000000:",
            "--min-edge[Kleinste Kante c]:Zahl:",
            "--workers[Workerzahl]:Zahl:",
            "--range-size[Paketgröße]:Zahl:",
            "--priority[Task-Priorität]:Priorität:((\(priorities)))",
            "--tune[Worker und Paketgröße vorschlagen]",
            "--time-limit[Zeitbudget der aktiven Laufzeit, z. B. 90m]:Dauer:",
            "--store[Datenbank verwenden, ohne Pfad die zentrale]::Datenbank:_files -g '*.sqlite'",
            "--check[Reihe nachrechnen und vergleichen]:Reihe (id oder Name):",
            "--continue[Suchlauf auf bestehender Reihe]:Reihe (id oder Name):",
            "--recheck[Mit --check auch bestandene Bereiche prüfen]",
            "--series[Reihen der Datenbank auflisten]",
            "--gaps[Lücken einer Reihe auflisten]:Reihe (id oder Name):",
            "--stats[Datenbankbestand und Zählreihe ausgeben]::Reihe (id oder Name, leer für alle):",
            "--backup[Datenbank sichern]:Sicherungsdatei:_files -g '*.sqlite'",
            "--external[Reihe mit veröffentlichter Liste abgleichen]:Reihe (id oder Name):",
            "--list[Ziegelliste für --external bzw. Zieldatei für --export]:Liste:_files",
            "--export[Testreferenz schreiben]:Reihe (id oder Name):",
            "--source[Quelle der Liste]:Quelle:",
            "--as-of[Stand der Liste]:Stand:",
            "--all[Alle Ziegel ausgeben]",
            "--add-ons[Alle Add-ons an oder aus]:an/aus:(on off)",
        ]
        for descriptor in AddOnCatalog.all {
            switch descriptor.kind {
            case .toggle: specs.append("\(descriptor.cliOption)[\(descriptor.guiLabel)]:an/aus:(on off)")
            case .count: specs.append("\(descriptor.cliOption)[\(descriptor.guiLabel)]:Zahl:")
            }
        }
        return specs
    }

    /// Setzt eine Angabe in einfache Anführungszeichen der Shell.
    private static func quoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: #"'\''"#) + "'"
    }
}
