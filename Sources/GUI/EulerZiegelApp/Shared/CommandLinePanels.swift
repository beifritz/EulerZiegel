import AppKit

/// Menü „EulerZiegel“: Befehlszeile einrichten oder entfernen.
///
/// Beide Befehle fragen nach, rufen die CLI im App-Paket (`Contents/Helpers/eulerziegel`) mit
/// `--install` bzw. `--uninstall` auf und zeigen deren Meldungen. Die CLI kennt als einzige die
/// Ablageorte; die App entscheidet nichts selbst.
enum CommandLinePanels {
    @MainActor static func install() {
        run("--install",
            question: String(localized: "Befehlszeile einrichten?"),
            detail: String(localized: """
                Legt den Link ~/.local/bin/eulerziegel auf die CLI dieser App an, dazu die Manpage \
                und die zsh-Vervollständigung. ~/.zshrc bleibt unverändert.
                """),
            action: String(localized: "Einrichten"))
    }

    @MainActor static func uninstall() {
        run("--uninstall",
            question: String(localized: "Befehlszeile entfernen?"),
            detail: String(localized: "Entfernt Link, Manpage und Vervollständigung, soweit sie von „Befehlszeile einrichten“ stammen."),
            action: String(localized: "Entfernen"))
    }

    /// Fragt nach, startet die CLI und zeigt Ausgabe und Fehler.
    @MainActor private static func run(_ argument: String, question: String, detail: String, action: String) {
        let confirm = NSAlert()
        confirm.messageText = question
        confirm.informativeText = detail
        confirm.addButton(withTitle: action)
        confirm.addButton(withTitle: String(localized: "Abbrechen"))
        guard confirm.runModal() == .alertFirstButtonReturn else { return }

        let result = NSAlert()
        do {
            let (status, output) = try execute(argument)
            result.messageText = status == 0 ? String(localized: "Erledigt") : String(localized: "Nicht ausgeführt")
            result.alertStyle = status == 0 ? .informational : .warning
            result.informativeText = output
        } catch {
            result.messageText = String(localized: "CLI nicht gestartet")
            result.alertStyle = .warning
            result.informativeText = error.localizedDescription
        }
        result.runModal()
    }

    /// Führt die CLI im App-Paket aus; die Laufzeit ist kurz, daher synchron.
    /// - Returns: Exitcode und zusammengefasste Ausgabe von stdout und stderr.
    private static func execute(_ argument: String) throws -> (Int32, String) {
        let cli = Bundle.main.bundleURL.appending(path: "Contents/Helpers/eulerziegel")
        guard FileManager.default.isExecutableFile(atPath: cli.path) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let process = Process()
        process.executableURL = cli
        process.arguments = [argument]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
