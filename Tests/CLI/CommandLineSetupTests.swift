import Foundation
import Testing
import EulerZiegelCore

/// Befehlszeile einrichten und entfernen in einem temporären Zuhause.
@Suite("Befehlszeile einrichten (--install, --uninstall)")
struct CommandLineSetupTests {
    let home: URL
    let fileManager = FileManager.default

    init() throws {
        home = fileManager.temporaryDirectory.appending(path: "EZSetup-\(UUID().uuidString)").resolvingSymlinksInPath()
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
    }

    /// Ein Binary namens `eulerziegel` in einem eigenen Ordner, z. B. `Release`.
    private func binary(_ folder: String) throws -> URL {
        let url = home.appending(path: "Products/\(folder)/eulerziegel")
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        fileManager.createFile(atPath: url.path, contents: Data())
        return url
    }

    private func setup(_ executable: URL, path: String = "/usr/bin") -> CommandLineSetup {
        CommandLineSetup(home: home, executable: executable, environment: ["PATH": path],
                         manPage: ManPage.text(version: "0.0.0"), completion: ZshCompletion.script)
    }

    @Test("Einrichten, erneut einrichten, auf ein anderes Binary umstellen, entfernen")
    func roundTrip() throws {
        defer { try? fileManager.removeItem(at: home) }
        let release = try binary("Release")
        let first = try setup(release).install().lines
        #expect(first[0] == "Link: eingerichtet → ~/Products/Release/eulerziegel")
        #expect(first.contains("Manpage: eingerichtet (~/.local/share/man/man1/eulerziegel.1)"))
        #expect(first.contains("Vervollständigung: eingerichtet (~/.zsh/completions/_eulerziegel)"))
        #expect(first.contains { $0.contains("fpath=(~/.zsh/completions $fpath)") })
        #expect(first.contains { $0.contains("autoload -Uz compinit && compinit") })
        #expect(first.contains { $0.contains("export PATH=") })

        // Mit Oh My Zsh entfällt der Hinweis auf compinit.
        try "source $ZSH/oh-my-zsh.sh\n".write(to: home.appending(path: ".zshrc"), atomically: true, encoding: .utf8)
        let again = try setup(release, path: home.appending(path: ".local/bin").path).install().lines
        #expect(!again.contains { $0.contains("compinit && compinit") })
        #expect(again[0] == "Link: aktuell → ~/Products/Release/eulerziegel")
        #expect(again.contains("Manpage: aktuell (~/.local/share/man/man1/eulerziegel.1)"))
        #expect(!again.contains { $0.contains("export PATH=") })

        let debug = try binary("Debug")
        #expect(try setup(debug).install().lines[0] == "Link: aktualisiert → ~/Products/Debug/eulerziegel")
        let link = setup(debug).linkURL
        #expect(try fileManager.destinationOfSymbolicLink(atPath: link.path) == debug.path)

        let removed = setup(debug).uninstall().lines
        #expect(removed == ["Link: entfernt", "Manpage: entfernt", "Vervollständigung: entfernt"])
        #expect(!fileManager.fileExists(atPath: setup(debug).manURL.path))
        #expect(setup(debug).uninstall().lines[0] == "Link: nicht vorhanden")
    }

    @Test("Fremde Dateien und Links bleiben unberührt")
    func foreign() throws {
        defer { try? fileManager.removeItem(at: home) }
        let release = try binary("Release")
        let plain = setup(release)
        try fileManager.createDirectory(at: plain.linkURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(at: plain.linkURL, withDestinationURL: URL(filePath: "/usr/bin/true"))
        #expect(throws: CommandLineSetup.Failure.self) { try plain.install().lines }
        #expect(plain.uninstall().lines[0].hasPrefix("Link: fremder Link"))

        try fileManager.removeItem(at: plain.linkURL)
        try fileManager.createDirectory(at: plain.manURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "eigene Seite".write(to: plain.manURL, atomically: true, encoding: .utf8)
        #expect(try plain.install().lines.contains("Manpage: fremde Datei ~/.local/share/man/man1/eulerziegel.1 nicht angefasst"))
        #expect(plain.uninstall().lines.contains("Manpage: fremde Datei ~/.local/share/man/man1/eulerziegel.1 nicht angefasst"))
        #expect(try String(contentsOf: plain.manURL, encoding: .utf8) == "eigene Seite")
    }

    @Test("Unlesbare fremde Datei bleibt unberührt")
    func unreadableForeign() throws {
        defer { try? fileManager.removeItem(at: home) }
        let plain = setup(try binary("Release"))
        // Kein gültiges UTF-8: darf weder als fehlend gelten noch überschrieben werden.
        let bytes = Data([0xFF, 0xFE, 0x00, 0xC3])
        try fileManager.createDirectory(at: plain.manURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: plain.manURL)
        #expect(try plain.install().lines.contains("Manpage: fremde Datei ~/.local/share/man/man1/eulerziegel.1 nicht angefasst"))
        #expect(plain.uninstall().lines.contains("Manpage: fremde Datei ~/.local/share/man/man1/eulerziegel.1 nicht angefasst"))
        #expect(try Data(contentsOf: plain.manURL) == bytes)
    }

    @Test("Ein gescheitertes Schreiben wird gemeldet und als Fehlschlag gekennzeichnet")
    func failedStep() throws {
        let plain = setup(try binary("Release"))
        let folder = plain.manURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        try fileManager.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        defer {
            try? fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            try? fileManager.removeItem(at: home)
        }
        let report = try plain.install()
        #expect(report.failed)
        #expect(report.lines.contains { $0.hasPrefix("Manpage: nicht geschrieben") })
        #expect(!plain.uninstall().failed)
    }

    @Test("Links an der Stelle der Manpage und eine bloße Erwähnung der Kennzeile bleiben unberührt")
    func linksAndMentions() throws {
        defer { try? fileManager.removeItem(at: home) }
        let plain = setup(try binary("Release"))
        // Link mit fehlendem Ziel: fileExists meldet ihn nicht, er darf trotzdem nicht ersetzt werden.
        try fileManager.createDirectory(at: plain.manURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(atPath: plain.manURL.path, withDestinationPath: home.appending(path: "fehlt.1").path)
        let message = "Manpage: fremder Link ~/.local/share/man/man1/eulerziegel.1 nicht angefasst"
        #expect(try plain.install().lines.contains(message))
        #expect(plain.uninstall().lines.contains(message))
        #expect(try fileManager.destinationOfSymbolicLink(atPath: plain.manURL.path) == home.appending(path: "fehlt.1").path)

        // Eigene Vervollständigung, die die Kennzeile nur erwähnt: weder ersetzt noch gelöscht.
        let own = "# Erzeugt mit: eulerziegel, von Hand angepasst\n"
        try fileManager.createDirectory(at: plain.completionURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try own.write(to: plain.completionURL, atomically: true, encoding: .utf8)
        #expect(plain.uninstall().lines.contains("Vervollständigung: fremde Datei ~/.zsh/completions/_eulerziegel nicht angefasst"))
        #expect(try String(contentsOf: plain.completionURL, encoding: .utf8) == own)

        // Volle Kennzeile, aber nicht an ihrer Stelle (Zeile 2 nach `#compdef`): ebenfalls fremd.
        let quoted = "#compdef eigenes\n# Notiz\n\(ZshCompletion.marker)\n"
        try quoted.write(to: plain.completionURL, atomically: true, encoding: .utf8)
        #expect(try plain.install().lines.contains("Vervollständigung: fremde Datei ~/.zsh/completions/_eulerziegel nicht angefasst"))
        #expect(plain.uninstall().lines.contains("Vervollständigung: fremde Datei ~/.zsh/completions/_eulerziegel nicht angefasst"))
        #expect(try String(contentsOf: plain.completionURL, encoding: .utf8) == quoted)
    }

    @Test("Eigene Vervollständigung im oh-my-zsh-Plugin wird aktualisiert statt verdoppelt")
    func plugin() throws {
        defer { try? fileManager.removeItem(at: home) }
        let plugin = home.appending(path: ".oh-my-zsh/custom/plugins/eulerziegel/_eulerziegel")
        try fileManager.createDirectory(at: plugin.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "#compdef eulerziegel\n\(ZshCompletion.marker)\nalt\n".write(to: plugin, atomically: true, encoding: .utf8)
        // Aus der GUI fehlt ~/.local/bin im PATH; die Erwähnung in ~/.zprofile genügt.
        try "export PATH=$HOME/.local/bin:$PATH\n".write(to: home.appending(path: ".zprofile"), atomically: true, encoding: .utf8)
        let setup = setup(try binary("Release"))
        let lines = try setup.install().lines
        #expect(!lines.contains { $0.contains("export PATH=") })
        #expect(lines.contains("Vervollständigung: aktualisiert (~/.oh-my-zsh/custom/plugins/eulerziegel/_eulerziegel)"))
        #expect(!fileManager.fileExists(atPath: setup.completionURL.path))
        #expect(try String(contentsOf: plugin, encoding: .utf8) == ZshCompletion.script)
        #expect(setup.uninstall().lines.contains("Vervollständigung im Plugin bleibt: ~/.oh-my-zsh/custom/plugins/eulerziegel/_eulerziegel"))
        #expect(fileManager.fileExists(atPath: plugin.path))
    }

    @Test("Manpage: Kennzeile, alle Optionen, roff-Maskierung")
    func manPage() {
        let text = ManPage.text(version: "1.2.3")
        #expect(text.hasPrefix(ManPage.marker + "\n.TH EULERZIEGEL 1"))
        #expect(CLIOptionTable.all.allSatisfy { text.contains(ManPage.escaped($0.name)) })
        #expect(text.contains(#"\fB\-q\fR, \fB\-\-quiet\fR"#))
        #expect(!text.split(separator: "\n").contains { $0.hasPrefix(".") && $0.contains("\t") })
        #expect(ManPage.escaped(".a-b\\") == #"\&.a\-b\e"#)
    }
}
