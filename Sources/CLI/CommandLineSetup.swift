import Foundation

/// Befehlszeile einrichten (`--install`) und entfernen (`--uninstall`), ohne Adminrechte.
///
/// Alles kommt aus dem aufrufenden Binary: Der Link `~/.local/bin/eulerziegel` zeigt auf genau
/// dieses (Debug, Release oder die CLI im App-Paket), Manpage und zsh-Vervollständigung werden
/// als Kopie geschrieben. Überschrieben oder entfernt werden nur eigene Dateien, erkennbar an der
/// Kennzeile (`ManPage.marker`, `ZshCompletion.marker`) an ihrer Stelle im erzeugten Text, und
/// nur ein Link auf ein Binary namens `eulerziegel`. Symbolische Links an der Stelle von Manpage
/// oder Vervollständigung gelten als fremd.
/// `~/.zshrc` bleibt unberührt; fehlt etwas, nennt die Ausgabe die Zeile zum Einfügen.
struct CommandLineSetup {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    /// Meldungen eines Aufrufs, eine je Zeile, und ob ein Schritt gescheitert ist.
    struct Report {
        var lines: [String] = []
        /// Ein Schreiben oder Entfernen ist gescheitert; die CLI endet dann mit Exitcode 1.
        var failed = false

        mutating func add(_ prefix: String, _ step: Step) {
            lines.append(prefix + step.text)
            if step.failed { failed = true }
        }
    }

    /// Ergebnis eines einzelnen Schritts.
    struct Step {
        let text: String
        var failed = false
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
    /// - Returns: Meldungen und ob ein Schritt gescheitert ist.
    /// - Throws: `Failure`, wenn an der Stelle des Links etwas Fremdes liegt.
    func install() throws -> Report {
        var report = Report(lines: [try installLink()])
        report.add("Manpage: ", place(manPage, at: manURL, marker: ManPage.marker))
        let plugins = pluginCompletions
        let own = plugins.filter(isOwn)
        for url in plugins where !isOwn(url) {
            report.lines.append("Vervollständigung: fremde Datei \(shown(url)) nicht angefasst")
        }
        for url in own {
            report.add("Vervollständigung: ", place(completion, at: url, marker: ZshCompletion.marker))
        }
        if own.isEmpty || fileManager.fileExists(atPath: completionURL.path) {
            report.add("Vervollständigung: ", place(completion, at: completionURL, marker: ZshCompletion.marker))
            if !zshrcMentions(".zsh/completions") {
                report.lines.append("  in ~/.zshrc vor compinit: fpath=(~/.zsh/completions $fpath)")
            }
            // Das zsh von macOS lädt Vervollständigungen erst mit compinit; Oh My Zsh ruft es selbst auf.
            if !zshrcMentions("compinit") && !zshrcMentions("oh-my-zsh.sh") {
                report.lines.append("  in ~/.zshrc danach: autoload -Uz compinit && compinit")
            }
        }
        // Eine GUI-App erbt nicht den PATH der Shell, daher zählt auch die Erwähnung in der Konfiguration.
        if !pathContains(linkURL.deletingLastPathComponent()) && !zshrcMentions(".local/bin") {
            report.lines.append("  in ~/.zshrc: export PATH=\"$HOME/.local/bin:$PATH\"")
        }
        return report
    }

    /// Entfernt Link, Manpage und Vervollständigung, soweit sie von `install` stammen.
    /// Vervollständigungen in oh-my-zsh-Plugins bleiben, das Plugin gehört dem Nutzer.
    /// - Returns: Meldungen und ob ein Schritt gescheitert ist.
    func uninstall() -> Report {
        var report = Report()
        if let destination = linkDestination {
            if URL(filePath: destination).lastPathComponent == "eulerziegel" {
                do {
                    try fileManager.removeItem(at: linkURL)
                    report.add("Link: ", Step(text: "entfernt"))
                } catch {
                    report.add("Link: ", Step(text: "nicht entfernt (\(error.localizedDescription))", failed: true))
                }
            } else {
                report.add("Link: ", Step(text: "fremder Link \(shown(linkURL)) nicht angefasst"))
            }
        } else {
            report.add("Link: ", Step(text: fileManager.fileExists(atPath: linkURL.path)
                                      ? "fremde Datei \(shown(linkURL)) nicht angefasst" : "nicht vorhanden"))
        }
        report.add("Manpage: ", remove(manURL, marker: ManPage.marker, like: manPage))
        report.add("Vervollständigung: ", remove(completionURL, marker: ZshCompletion.marker, like: completion))
        for url in pluginCompletions {
            report.lines.append("Vervollständigung im Plugin bleibt: \(shown(url))")
        }
        return report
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
            try replaceLink()
            return "Link: aktualisiert → \(target)"
        }
        if fileManager.fileExists(atPath: linkURL.path) {
            throw Failure(message: "\(shown(linkURL)) ist eine fremde Datei, nicht angefasst.")
        }
        try fileManager.createDirectory(at: linkURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fileManager.createSymbolicLink(at: linkURL, withDestinationURL: executable)
        return "Link: eingerichtet → \(target)"
    }

    /// Legt den neuen Link unter einem freien Namen an und tauscht ihn per `rename` atomar aus,
    /// damit der bisherige Link bis zuletzt gilt.
    private func replaceLink() throws {
        let temporary = linkURL.deletingLastPathComponent().appending(path: ".eulerziegel-\(UUID().uuidString)")
        try fileManager.createSymbolicLink(at: temporary, withDestinationURL: executable)
        guard rename(temporary.path, linkURL.path) == 0 else {
            let reason = String(cString: strerror(errno))
            try? fileManager.removeItem(at: temporary)
            throw Failure(message: "\(shown(linkURL)) nicht aktualisiert (\(reason)).")
        }
    }

    // MARK: - Dateien

    /// Ob an der Stelle ein symbolischer Link liegt, auch mit fehlendem Ziel.
    private func isSymbolicLink(_ url: URL) -> Bool {
        (try? fileManager.destinationOfSymbolicLink(atPath: url.path)) != nil
    }

    /// Schreibt eine eigene Datei, wenn sie fehlt oder veraltet ist; fremde Dateien bleiben.
    /// Eine vorhandene Datei, die sich nicht als UTF-8 lesen lässt, gilt als fremd.
    private func place(_ content: String, at url: URL, marker: String) -> Step {
        if isSymbolicLink(url) { return Step(text: "fremder Link \(shown(url)) nicht angefasst") }
        var existing: String?
        if fileManager.fileExists(atPath: url.path) {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else {
                return Step(text: "fremde Datei \(shown(url)) nicht angefasst")
            }
            existing = text
        }
        if existing == content { return Step(text: "aktuell (\(shown(url)))") }
        if let existing, !Self.carries(marker, like: content, in: existing) {
            return Step(text: "fremde Datei \(shown(url)) nicht angefasst")
        }
        do {
            try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try content.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            return Step(text: "nicht geschrieben (\(error.localizedDescription))", failed: true)
        }
        return Step(text: (existing == nil ? "eingerichtet" : "aktualisiert") + " (\(shown(url)))")
    }

    /// Entfernt eine eigene Datei, erkennbar an derselben Kennzeile wie beim Schreiben.
    private func remove(_ url: URL, marker: String, like template: String) -> Step {
        if isSymbolicLink(url) { return Step(text: "fremder Link \(shown(url)) nicht angefasst") }
        guard fileManager.fileExists(atPath: url.path) else { return Step(text: "nicht vorhanden") }
        guard let existing = try? String(contentsOf: url, encoding: .utf8), Self.carries(marker, like: template, in: existing) else {
            return Step(text: "fremde Datei \(shown(url)) nicht angefasst")
        }
        do {
            try fileManager.removeItem(at: url)
        } catch {
            return Step(text: "nicht entfernt (\(error.localizedDescription))", failed: true)
        }
        return Step(text: "entfernt")
    }

    private func isOwn(_ url: URL) -> Bool {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return false }
        return Self.carries(ZshCompletion.marker, like: completion, in: text)
    }

    /// Ob `text` die Kennzeile in derselben Zeile trägt wie der erzeugte Text `template`;
    /// eine Erwähnung an anderer Stelle macht eine Datei nicht zur eigenen.
    private static func carries(_ marker: String, like template: String, in text: String) -> Bool {
        let expected = template.split(separator: "\n", omittingEmptySubsequences: false)
        guard let line = expected.firstIndex(where: { $0 == marker }) else { return false }
        let actual = text.split(separator: "\n", maxSplits: line + 1, omittingEmptySubsequences: false)
        return actual.count > line && actual[line] == marker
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
