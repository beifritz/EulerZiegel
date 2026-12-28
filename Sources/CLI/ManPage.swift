import EulerZiegelCore
import Foundation

/// Erzeugt die Manpage `eulerziegel(1)` (`--manpage`) im Format man(7).
///
/// Der Optionsteil kommt aus `CLIOptionTable`, derselben Quelle wie `--help` und die
/// Vervollständigung; Beschreibung, Beispiele, Exitcodes, Signale und Dateien stehen hier fest.
enum ManPage {
    /// Kennzeile am Anfang; `--install` und `--uninstall` erkennen daran eigene Dateien.
    static let marker = #".\" Erzeugt mit: eulerziegel --manpage"#

    /// Vollständige Seite für `man1/eulerziegel.1`.
    /// - Parameter version: Versionsangabe für die Fußzeile, z. B. `0.44.0`.
    static func text(version: String) -> String {
        var lines = [marker,
                     #".TH EULERZIEGEL 1 "" "eulerziegel \#(version)" "EulerZiegel""#,
                     ".SH NAME",
                     #"eulerziegel \- primitive Euler-Ziegel suchen, ablegen und prüfen"#,
                     ".SH ÜBERSICHT",
                     #".B eulerziegel"#,
                     #"[\fIOptionen\fR]"#,
                     ".SH BESCHREIBUNG"]
        lines += paragraphs([
            """
            Sucht primitive Euler-Ziegel: Quader mit ganzzahligen Kanten a > b > c, deren drei \
            Flächendiagonalen ganzzahlig sind. Gesucht wird nach der größten Kante a in den Bereichen \
            von --ranges; Verfahren und Ausführungsart wählen --algo und --mode, Optionsachsen --option. \
            Ohne Angaben rechnet gaussian/direct mit einem Worker.
            """,
            """
            Mit --store legt die CLI Funde und Abdeckung in einer SQLite-Datenbank ab. Gleicher Suchweg, \
            gleiche Optionen und gleiche kleinste Kante bilden eine Reihe; --continue rechnet nur ihre \
            Lücken, --check rechnet sie nach und vergleicht.
            """,
            """
            Die Ausgabe hat drei Stufen: -q nur Ergebnis, Ziegelzahl und Dauer, ohne Angabe Start- und \
            Endblock, -v zusätzlich alle Einstellungen, Laufzeitanalyse und Rechenzeiten. --tsv schreibt \
            Tabellen und die Endzeile eines Laufs als TSV für Skripte. Tabellen werden im Terminal auf dessen \
            Breite gekürzt. Zahlen werden im regionalen Format gelesen und ausgegeben, JSON-Profile enthalten \
            unformatierte Zahlen.
            """,
            """
            Der Fortschritt steht etwa sekündlich auf stderr, im Terminal als Zeile mit Balken, die sich \
            überschreibt, umgeleitet als eine Zeile je Meldung. Nach der ersten Paketwelle nennt er eine \
            Restzeit. --progress off, -q und --tsv blenden ihn aus.
            """,
        ])
        lines.append(".SH OPTIONEN")
        for group in CLIOption.Group.allCases {
            lines.append(".SS \(escaped(group.title))")
            for option in CLIOptionTable.all where option.group == group {
                let text = option.details.map { "\(option.summary). \($0)" } ?? option.summary
                lines += [".TP", signature(option), escaped(text)]
            }
        }
        lines.append(".SH PAUSE UND ABBRUCH")
        lines += paragraphs([
            """
            Ctrl-Z pausiert einen Such- oder Prüflauf an der nächsten Teilstückgrenze, sichert Empfangenes \
            und hält den Prozess dann an. fg setzt im Vordergrund fort, bg im Hintergrund; dort entfällt \
            die Fortschrittszeile. kill -USR1 <pid> pausiert ohne anzuhalten, kill -USR2 <pid> setzt fort; \
            die Prozesskennung zeigt -v beim Start. Eine Pause per USR1 bleibt auch nach fg bestehen, bis \
            USR2 sie aufhebt.
            """,
            """
            Bis zum Anhalten zählt die Statuszeile die offenen Teilstücke herunter. Danach hält der Prozess \
            keine Schreibsperre, andere Läufe nutzen die Datenbank weiter, und die Pause zählt nicht zur \
            Laufzeit. Ein zweites Ctrl-Z vorher hält sofort an, auch mitten im Sichern.
            """,
            """
            Ctrl-C und kill <pid> brechen kooperativ ab, sichern Empfangenes und geben die Ergebnisse als \
            unvollständig aus. Mit Datenbank setzt --continue den Rest fort.
            """,
        ])
        lines.append(".SH EXITCODES")
        for (code, meaning) in [("0", "Erfolg"),
                                ("1", "Abweichungen bei --check oder --external"),
                                ("2", "ungültige Argumente, Profile oder Fehler"),
                                ("3", "Zeitbudget (--time-limit) erreicht"),
                                ("130", "Abbruch mit Ctrl-C oder kill")] {
            lines += [".TP", ".B \(code)", escaped(meaning)]
        }
        lines.append(".SH UMGEBUNG")
        lines += [".TP", ".B EULERZIEGEL_STORE",
                  escaped("Datenbank für --store ohne Pfad statt der zentralen.")]
        lines.append(".SH DATEIEN")
        for (path, meaning) in [
            ("~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite", "zentrale Datenbank"),
            ("~/.local/bin/eulerziegel", "Link auf die CLI, angelegt von --install"),
            ("~/.local/share/man/man1/eulerziegel.1", "diese Seite, angelegt von --install"),
            ("~/.zsh/completions/_eulerziegel", "zsh-Vervollständigung, angelegt von --install"),
        ] {
            lines += [".TP", ".I \(escaped(path))", escaped(meaning)]
        }
        lines.append(".SH BEISPIELE")
        for (command, meaning) in [
            ("eulerziegel --ranges 1-1000000 --workers 4", "erste Million größter Kanten mit vier Workern"),
            ("eulerziegel --store --ranges 1-10000000 --tune", "ablegen, Worker und Paketgröße abstimmen"),
            ("eulerziegel --store --continue 1", "Lücken der Reihe 1 rechnen"),
            ("eulerziegel --store --series", "Reihen der Datenbank auflisten"),
            ("eulerziegel --tsv -q --ranges 1-100000", "Endzeile für ein Skript"),
            ("eulerziegel --install", "Befehlszeile einrichten: Link, Manpage, Vervollständigung"),
        ] {
            lines += [".TP", ".B \(escaped(command))", escaped(meaning)]
        }
        lines += [".SH SIEHE AUCH", escaped("README, docs/Anleitung.md, docs/Ergebnisablage.md und docs/Profilformat.md im Projekt EulerZiegel.")]
        return lines.joined(separator: "\n") + "\n"
    }

    /// Absätze mit `.PP` davor.
    private static func paragraphs(_ texts: [String]) -> [String] {
        texts.flatMap { [".PP", escaped($0)] }
    }

    /// Option fett mit Platzhalter kursiv, z. B. `\fB\-q\fR, \fB\-\-quiet\fR`.
    private static func signature(_ option: CLIOption) -> String {
        let names = ([option.short].compactMap { $0 } + [option.name]).map { #"\fB\#(escaped($0))\fR"# }
            .joined(separator: ", ")
        guard let argument = option.argument else { return names }
        let placeholder = #"\fI\#(escaped(argument))\fR"#
        return names + " " + (option.optionalArgument ? "[\(placeholder)]" : placeholder)
    }

    /// Maskiert Rückstrich und Bindestrich für roff und schützt Zeilen, die mit `.` oder `'` beginnen.
    static func escaped(_ text: String) -> String {
        let body = text.replacingOccurrences(of: #"\"#, with: #"\e"#).replacingOccurrences(of: "-", with: #"\-"#)
        return body.hasPrefix(".") || body.hasPrefix("'") ? #"\&"# + body : body
    }
}
