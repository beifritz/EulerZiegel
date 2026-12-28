import EulerZiegelCore
import Foundation

/// Erzeugt die zsh-Vervollständigung (`--completion zsh`) aus `CLIOptionTable`, derselben Quelle
/// wie `--help`.
enum ZshCompletion {
    /// Kennzeile im Skript; `--install` und `--uninstall` erkennen daran eigene Dateien.
    static let marker = "# Erzeugt mit: eulerziegel --completion zsh"

    /// Vollständiges Skript für `fpath` (Datei `_eulerziegel`) oder zum Einlesen mit `source`.
    static var script: String {
        let specs = specifications.map { "    \(quoted($0))" }.joined(separator: " \\\n")
        return """
            #compdef eulerziegel
            \(marker)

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

    /// Eine `_arguments`-Angabe je Option aus `CLIOptionTable`. Beschreibungen ohne `:`, `[` und `]`.
    static var specifications: [String] {
        CLIOptionTable.all.flatMap { option in
            [option.short].compactMap { $0 }.map { "\($0)[\(option.summary)]" } + [specification(option)]
        }
    }

    /// Angabe einer Option mit Wertaktion, z. B. `--workers[Workerzahl]:Zahl:`.
    private static func specification(_ option: CLIOption) -> String {
        let prefix = option.standalone ? "(- *)" : option.repeatable ? "*" : ""
        let summary = option.summary.replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "[", with: "(").replacingOccurrences(of: "]", with: ")")
        guard let argument = option.argument else { return "\(prefix)\(option.name)[\(summary)]" }
        let separator = option.optionalArgument ? "::" : ":"
        let hint = argument.filter { $0 != "<" && $0 != ">" }
        return "\(prefix)\(option.name)[\(summary)]\(separator)\(action(option.completion, hint: hint))"
    }

    /// Hinweis und Aktion des Werts, z. B. `Zahl:` oder `an/aus:(on off)`.
    private static func action(_ completion: CLIOption.Completion?, hint: String) -> String {
        switch completion {
        case .free(let text)?: "\(text):"
        case .values(let values)?: "\(hint):(\(values.joined(separator: " ")))"
        case .described(let values)?:
            "\(hint):((\(values.map { "\($0.value)\\:\($0.title.replacingOccurrences(of: " ", with: "\\ "))" }.joined(separator: " "))))"
        case .files(let pattern)?: pattern == "*" ? "\(hint):_files" : "\(hint):_files -g '\(pattern)'"
        case nil: "\(hint):"
        }
    }

    /// Setzt eine Angabe in einfache Anführungszeichen der Shell.
    private static func quoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: #"'\''"#) + "'"
    }
}
