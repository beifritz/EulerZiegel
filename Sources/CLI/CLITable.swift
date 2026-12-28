import Darwin
import EulerZiegelCore
import Foundation

/// Ausgabeform der CLI: Menge (`-q`, Standard, `-v`) und Form (Text oder `--tsv`).
struct CLIOutputStyle: Equatable {
    enum Level: Equatable { case quiet, normal, verbose }

    var level: Level = .normal
    /// Tabellen als TSV für Skripte; Begleittext entfällt wie bei `-q`.
    var tsv = false

    /// Ob Begleittext (Startblock, Statuszeile, Hinweise) erscheint.
    var showsChatter: Bool { level != .quiet && !tsv }
    var isVerbose: Bool { level == .verbose }
}

/// Gemeinsame Tabellenausgabe der CLI: Jede Liste beschreibt ihre Spalten einmal, `render`
/// schreibt sie für Menschen (ausgerichtet, deutsche Zahlen) oder als TSV für Skripte.
///
/// TSV: Kopfzeile mit den Schlüsseln der Spalten, Tabulator als Trenner, Zahlen ohne
/// Tausenderpunkt mit Dezimalpunkt, Dauern in Sekunden, Anteile als Bruch ohne Exponent.
struct CLITable {
    /// Zellwert; die Form entscheidet über die Darstellung.
    enum Cell {
        case text(String)
        case int(Int)
        case seconds(Double)
        case share(Double)
        case empty
    }

    struct Column {
        /// Spaltenkopf für Menschen.
        let title: String
        /// Spaltenkopf in TSV, ASCII ohne Leerzeichen.
        let key: String
        /// Zahlen stehen rechtsbündig.
        var trailing = false
    }

    let columns: [Column]
    var rows: [[Cell]] = []

    /// Tabelle als Text in der gewählten Form.
    /// - Parameters:
    ///   - tsv: TSV statt ausgerichteter Spalten.
    ///   - width: Höchste Zeilenbreite für Menschen; die letzte Spalte wird gekürzt. nil kürzt nicht.
    /// - Returns: Zeilen mit abschließendem Zeilenumbruch.
    func render(tsv: Bool, width: Int? = nil) -> String {
        if tsv {
            let lines = [columns.map(\.key)] + rows.map { $0.map(Self.machine) }
            return lines.map { $0.joined(separator: "\t") }.joined(separator: "\n") + "\n"
        }
        let cells = [columns.map(\.title)] + rows.map { $0.map(Self.human) }
        let widths = columns.indices.map { index in cells.map { $0[index].count }.max() ?? 0 }
        let lines = cells.map { row in
            row.indices.map { index -> String in
                let text = row[index]
                // Die letzte linksbündige Spalte bleibt ohne Auffüllung.
                if index == row.count - 1 && !columns[index].trailing { return text }
                let padding = String(repeating: " ", count: widths[index] - text.count)
                return columns[index].trailing ? padding + text : text + padding
            }
            .joined(separator: "  ")
        }
        return lines.map { line in
            guard let width, line.count > width else { return line }
            return String(line.prefix(width - 1)) + "…"
        }
        .joined(separator: "\n") + "\n"
    }

    private static func human(_ cell: Cell) -> String {
        switch cell {
        case .text(let text): text
        case .int(let value): value.formatted(.number)
        case .seconds(let value): Duration.seconds(value).formatted(RunDurationFormat.style)
        case .share(let value): value.formatted(.percent.precision(.significantDigits(1...2)))
        case .empty: "–"
        }
    }

    private static func machine(_ cell: Cell) -> String {
        switch cell {
        // Tabulatoren und Umbrüche im Text würden Spalten verschieben.
        case .text(let text): text.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ")
        case .int(let value): String(value)
        case .seconds(let value): String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), value)
        // Ohne Exponentenschreibweise, damit Tabellenkalkulationen den Wert direkt lesen.
        case .share(let value):
            value.formatted(.number.locale(Locale(identifier: "en_US_POSIX")).grouping(.never)
                .precision(.significantDigits(1...6)))
        case .empty: ""
        }
    }

    /// Spalten des Terminals auf stdout; nil ohne Terminal (Datei, Pipe), dann wird nicht gekürzt.
    static var terminalWidth: Int? {
        guard isatty(STDOUT_FILENO) == 1 else { return nil }
        var window = winsize()
        guard ioctl(STDOUT_FILENO, TIOCGWINSZ, &window) == 0, window.ws_col > 0 else { return nil }
        return Int(window.ws_col)
    }
}

extension CLITable {
    /// Fähigkeiten je Suchweg (`--capabilities`): Achsen und Primitivsuche, darunter die
    /// wegabhängigen Add-ons; `*` markiert den bevorzugten Weg des Algorithmus.
    ///
    /// Achsen nur mit `off`/`on` stehen nur mit Namen. Standardwerte erst mit `-v`. In TSV eine
    /// Zeile je Suchweg mit allen Angaben.
    /// - Parameter output: Menge und Form der Ausgabe.
    /// - Returns: Text in der gewählten Form.
    static func capabilities(_ output: CLIOutputStyle) -> String {
        let pathAddOns = AddOnCatalog.path
        if output.tsv {
            var table = CLITable(columns: [.init(title: "", key: "suchweg"), .init(title: "", key: "bevorzugt"),
                                           .init(title: "", key: "primitiv"), .init(title: "", key: "achsen"),
                                           .init(title: "", key: "addons")])
            table.rows = EulerCore.Path.all.map { path in
                [.text(path.id), .text(path.isPreferred ? "ja" : "nein"),
                 .text(path.searchesPrimitiveBricks ? "schnell" : "Filter"), .text(CapabilityText.axes(path)),
                 .text(pathAddOns.filter { path.addOns.contains($0.addOn) }.map(\.addOn.rawValue).joined(separator: ","))]
            }
            return table.render(tsv: true)
        }
        func name(_ path: EulerCore.Path) -> String { path.id + (path.isPreferred ? " *" : "") }
        var axes = CLITable(columns: [.init(title: "Suchweg", key: "suchweg"), .init(title: "primitiv", key: "primitiv"),
                                      .init(title: "Achsen", key: "achsen")])
        axes.rows = EulerCore.Path.all.map { path in
            let onOff = path.options.allSatisfy { Set($0.values) == ["off", "on"] }
            let text = path.options.isEmpty ? "–"
                : onOff ? path.options.map(\.key).joined(separator: ", ") + " (off/on)" : CapabilityText.axes(path)
            return [.text(name(path)), .text(path.searchesPrimitiveBricks ? "schnell" : "Filter"), .text(text)]
        }
        var addOns = CLITable(columns: [.init(title: "Suchweg", key: "suchweg"), .init(title: "Add-ons des Suchwegs", key: "addons")])
        addOns.rows = EulerCore.Path.all.map { path in
            let names = pathAddOns.filter { path.addOns.contains($0.addOn) }.map(\.shortLabel)
            return [.text(name(path)), .text(names.isEmpty ? "–" : names.joined(separator: ", "))]
        }
        let width = terminalWidth
        var text = axes.render(tsv: false, width: width) + "\n" + addOns.render(tsv: false, width: width) + "\n"
        text += "Allgemein (alle Suchwege): " + AddOnCatalog.general.map(\.shortLabel).joined(separator: ", ") + "\n"
        text += "Standard: \(EulerCore.Configuration.defaultAlgorithm.rawValue)/\(EulerCore.Configuration.defaultMode.rawValue);"
            + " * bevorzugter Weg ohne --mode\n"
        if output.isVerbose {
            text += "Standardwerte: " + EulerCore.Path.all.flatMap(\.options).reduce(into: [String: String]()) { $0[$1.key] = $1.defaultValue }
                .sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", ") + "\n"
        }
        return text
    }
}
