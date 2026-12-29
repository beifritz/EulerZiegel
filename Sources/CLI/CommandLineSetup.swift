import Foundation

/// Befehlszeile einrichten (`--install`) und entfernen (`--uninstall`), ohne Adminrechte.
///
/// Alles kommt aus dem aufrufenden Binary: Der Link `~/.local/bin/eulerziegel` zeigt auf genau
/// dieses (Debug, Release oder die CLI im App-Paket), Manpage und zsh-Vervollständigung werden
/// als Kopie geschrieben. Überschrieben oder entfernt werden nur eigene Dateien, erkennbar an der
/// Kennzeile „Erzeugt mit: eulerziegel“, und nur ein Link auf ein Binary namens `eulerziegel`.
/// `~/.zshrc` bleibt unberührt; fehlt etwas, nennt die Ausgabe die Zeile zum Einfügen.
struct CommandLineSetup {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    let home: URL
    /// Ziel des Links, Symlinks bereits aufgelöst.
    let executable: URL
    /// Umgebung des Aufrufs, für `PATH`, `ZSH` und `ZSH_CUSTOM`.
    let environment: [String: String]
    let manPage: String
    let completion: String
    private let fileManager = FileManager.default

    init(home: URL, executable: URL, environment: [String: String], manPage: String, completion: String) {
        self.home = home
        self.executable = executable
        self.environment = environment
        self.manPage = manPage
        self.completion = completion
    }

    var linkURL: URL { home.appending(path: ".local/bin/eulerziegel") }
    var manURL: URL { home.appending(path: ".local/share/man/man1/eulerziegel.1") }
    var completionURL: URL { home.appending(path: ".zsh/completions/_eulerziegel") }

    /// Richtet Link, Manpage und Vervollständigung ein oder aktualisiert sie.
    /// - Returns: Meldungen, eine je Zeile.
    /// - Throws: `Failure`, wenn an der Stelle des Links etwas Fremdes liegt.
    func install() throws -> [String] {
        var lines = [try installLink()]
        lines.append("Manpage: " + place(manPage, at: manURL, marker: ManPage.marker))
        let plugins = pluginCompletions
        let own = plugins.filter(isOwn)
        for url in plugins where !isOwn(url) {
            lines.append("Vervollständigung: fremde Datei \(shown(url)) nicht angefasst")
        }
        for url in own {
            lines.append("Vervollständigung: " + place(completion, at: url, marker: ZshCompletion.marker))
        }
        if own.isEmpty || fileManager.fileExists(atPath: completionURL.path) {
            lines.append("Vervollständigung: " + place(completion, at: completionURL, marker: ZshCompletion.marker))
            if !zshrcMentions(".zsh/completions") {
                lines.append("  in ~/.zshrc vor compinit: fpath=(~/.zsh/completions $fpath)")
            }
            // Das zsh von macOS lädt Vervollständigungen erst mit compinit; Oh My Zsh ruft es selbst auf.
            if !zshrcMentions("compinit") && !zshrcMentions("oh-my-zsh.sh") {
                lines.append("  in ~/.zshrc danach: autoload -Uz compinit && compinit")
            }
        }
        // Eine GUI-App erbt nicht den PATH der Shell, daher zählt auch die Erwähnung in der Konfiguration.
        if !pathContains(linkURL.deletingLastPathComponent()) && !zshrcMentions(".local/bin") {
            lines.append("  in ~/.zshrc: export PATH=\"$HOME/.local/bin:$PATH\"")
        }
        return lines
    }

    /// Entfernt Link, Manpage und Vervollständigung, soweit sie von `install` stammen.
    /// Vervollständigungen in oh-my-zsh-Plugins bleiben, das Plugin gehört dem Nutzer.
    /// - Returns: Meldungen, eine je Zeile.
    func uninstall() -> [String] {
        var lines: [String]
        if let destination = linkDestination {
            if URL(filePath: destination).lastPathComponent == "eulerziegel" {
                try? fileManager.removeItem(at: linkURL)
                lines = ["Link: entfernt"]
            } else {
                lines = ["Link: fremder Link \(shown(linkURL)) nicht angefasst"]
            }
        } else {
            lines = [fileManager.fileExists(atPath: linkURL.path)
                     ? "Link: fremde Datei \(shown(linkURL)) nicht angefasst" : "Link: nicht vorhanden"]
        }
        lines.append("Manpage: " + remove(manURL))
        lines.append("Vervollständigung: " + remove(completionURL))
        for url in pluginCompletions {
            lines.append("Vervollständigung im Plugin bleibt: \(shown(url))")
        }
        return lines
    }

    // MARK: - Link

    private var linkDestination: String? {
        try? fileManager.destinationOfSymbolicLink(atPath: linkURL.path)
    }

    private func installLink() throws -> String {
        let target = shown(executable)
        if let destination = linkDestination {
            let current = URL(filePath: destination, relativeTo: linkURL.deletingLastPathComponent())
            if current.standardizedFileURL.resolvingSymlinksInPath().path == executable.path {
                return "Link: aktuell → \(target)"
            }
            guard current.lastPathComponent == "eulerziegel" else {
                throw Failure(message: "\(shown(linkURL)) zeigt auf \(destination), nicht angefasst.")
            }
            try fileManager.removeItem(at: linkURL)
            try fileManager.createSymbolicLink(at: linkURL, withDestinationURL: executable)
            return "Link: aktualisiert → \(target)"
        }
        if fileManager.fileExists(atPath: linkURL.path) {
            throw Failure(message: "\(shown(linkURL)) ist eine fremde Datei, nicht angefasst.")
        }
        try fileManager.createDirectory(at: linkURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(at: linkURL, withDestinationURL: executable)
        return "Link: eingerichtet → \(target)"
    }

    // MARK: - Dateien

    /// Schreibt eine eigene Datei, wenn sie fehlt oder veraltet ist; fremde Dateien bleiben.
    /// Eine vorhandene Datei, die sich nicht als UTF-8 lesen lässt, gilt als fremd.
    private func place(_ content: String, at url: URL, marker: String) -> String {
        var existing: String?
        if fileManager.fileExists(atPath: url.path) {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else {
                return "fremde Datei \(shown(url)) nicht angefasst"
            }
            existing = text
        }
        if existing == content { return "aktuell (\(shown(url)))" }
        if let existing, !existing.contains(marker) { return "fremde Datei \(shown(url)) nicht angefasst" }
        do {
            try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try content.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            return "nicht geschrieben (\(error.localizedDescription))"
        }
        return (existing == nil ? "eingerichtet" : "aktualisiert") + " (\(shown(url)))"
    }

    /// Entfernt eine eigene Datei.
    private func remove(_ url: URL) -> String {
        guard fileManager.fileExists(atPath: url.path) else { return "nicht vorhanden" }
        guard let existing = try? String(contentsOf: url, encoding: .utf8), existing.contains("Erzeugt mit: eulerziegel") else { return "fremde Datei \(shown(url)) nicht angefasst" }
        do {
            try fileManager.removeItem(at: url)
        } catch {
            return "nicht entfernt (\(error.localizedDescription))"
        }
        return "entfernt"
    }

    private func isOwn(_ url: URL) -> Bool {
        (try? String(contentsOf: url, encoding: .utf8))?.contains(ZshCompletion.marker) ?? false
    }

    // MARK: - Umgebung

    /// `_eulerziegel` in eigenen oh-my-zsh-Plugins; die Shell selbst gibt `fpath` nicht weiter.
    private var pluginCompletions: [URL] {
        let ohMyZsh = environment["ZSH"].map { URL(filePath: $0) } ?? home.appending(path: ".oh-my-zsh")
        let custom = environment["ZSH_CUSTOM"].map { URL(filePath: $0) } ?? ohMyZsh.appending(path: "custom")
        let plugins = custom.appending(path: "plugins")
        let names = (try? fileManager.contentsOfDirectory(atPath: plugins.path)) ?? []
        return names.sorted().map { plugins.appending(path: "\($0)/_eulerziegel") }
            .filter { fileManager.fileExists(atPath: $0.path) }
    }

    private func pathContains(_ directory: URL) -> Bool {
        (environment["PATH"] ?? "").split(separator: ":").contains { URL(filePath: String($0)).standardizedFileURL.path == directory.standardizedFileURL.path }
    }

    /// Ob `~/.zshrc` oder `~/.zprofile` den Text enthält.
    private func zshrcMentions(_ text: String) -> Bool {
        [".zshrc", ".zprofile"].contains { name in
            (try? String(contentsOf: home.appending(path: name), encoding: .utf8))?.contains(text) ?? false
        }
    }

    /// Pfad mit `~` für das Zuhause.
    private func shown(_ url: URL) -> String {
        let path = url.path
        return path.hasPrefix(home.path + "/") ? "~" + path.dropFirst(home.path.count) : path
    }
}
