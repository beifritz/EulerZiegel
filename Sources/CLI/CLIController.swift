import Darwin
import Dispatch
import EulerZiegelCore
import Foundation
import Synchronization

/// Verwendet dieselben Messgrößen wie die App.
private func writeAnalysis(_ phase: EulerCore.Progress.Snapshot?) {
    guard let phase, let analysis = RunAnalysis(phase) else { return }
    writeOutput("Laufzeitanalyse: \(analysis.rateText) Kanten/s | \(analysis.measurements)\n")
}

/// Sammelt Teilresultate und schreibt die laufende Terminalausgabe.
private actor CLIProgress {
    private let options: CLIOptions
    private let path: EulerCore.Path
    private let started = ContinuousClock.now
    private var bricks: [Brick] = []
    /// Summe der gelieferten Tripelzahlen; nil, solange kein Bereich eine Zählung liefert.
    private var tripletCount: Int?
    private var filterStatistics: EulerCore.FilterStatistics?
    private var phaseProgress: EulerCore.Progress?

    init(options: CLIOptions) {
        self.options = options
        self.path = options.configuration.path
    }

    func setProgress(_ progress: EulerCore.Progress) {
        phaseProgress = progress
    }

    func accept(_ batch: EulerCore.Batch) {
        if let count = batch.tripletCount { tripletCount = (tripletCount ?? 0) + count }
        if let statistics = batch.filterStatistics {
            filterStatistics = (filterStatistics ?? EulerCore.FilterStatistics()) + statistics
        }
        bricks.append(contentsOf: batch.bricks)
    }

    /// Schreibt eine kompakte Fortschrittszeile, z. B.
    /// `Suche 38 % | Pakete 21/60 | Ziegel 959 | 3,009s`.
    /// Die Phasenaufteilung der Laufzeit steht nur im Endblock.
    /// - Parameter control: Pausensteuerung; bei angeforderter Pause zählt die Zeile die offenen Pakete herunter.
    func status(control: EulerCore.RunControl? = nil) {
        let phase = phaseProgress?.snapshot()
        let elapsed = phase?.elapsed ?? started.duration(to: .now)
        var parts: [String] = []
        if let control, let pause = pauseText(control) {
            parts.append(pause)
        }
        if let phase {
            if phase.isPreparing {
                parts.append("Vorbereitung (\(path.preparationPhase))")
            } else if phase.searchDuration != nil {
                parts.append("\(path.searchPhase) \(phase.searchFraction.formatted(.percent.precision(.fractionLength(0))))")
            } else {
                parts.append("Vorbereitung")
            }
            parts.append("Pakete \(phase.completedRanges)/\(phase.totalRanges)")
        } else {
            parts.append("Vorbereitung")
        }
        parts.append("Ziegel \(bricks.count.formatted(.number))")
        parts.append(elapsed.formatted(RunDurationFormat.style))
        if let filterStatistics, let progress = FilterStatisticsText.progress(filterStatistics, for: path) {
            parts.append("Filter: \(progress)")
        }
        if let phase, let analysis = RunAnalysis(phase),
           let remaining = analysis.remainingText {
            parts.append("\(analysis.rateText) Kanten/s · noch ca. \(remaining)")
        }
        var line = parts.joined(separator: " | ")
        var window = winsize()
        if let phase, phase.searchDuration != nil,
           ioctl(STDERR_FILENO, TIOCGWINSZ, &window) == 0 {
            let width = Int(window.ws_col) - line.count - 4
            if width > 0 {
                let filled = phase.completedRanges == phase.totalRanges ? width
                    : min(width - 1, Int(phase.searchFraction * Double(width)))
                line += " [" + String(repeating: "#", count: filled)
                    + String(repeating: "-", count: width - filled) + "]"
            }
        }
        StatusLine.show(line)
    }

    /// Schreibt den Endblock: Ergebnis, Ziegelzahl und Dauer; im Standard dazu Filter, Ablage und
    /// eine Auswahl der Ziegel, mit `-v` Tripel, Vorbereitung und Laufzeitanalyse. Mit `--tsv`
    /// eine Kopf- und eine Datenzeile.
    /// - Parameters:
    ///   - incomplete: Ob der Lauf vorzeitig endete.
    ///   - reason: Grund bei unvollständigem Ergebnis.
    ///   - footer: Zusätzliche Zeilen, z. B. der Bestand der Reihe.
    ///   - verboseFooter: Zeilen nur mit `-v`, z. B. Rechenzeiten der Ablage.
    func finish(incomplete: Bool, reason: String = "abgebrochen", footer: [String] = [], verboseFooter: [String] = []) {
        let phase = phaseProgress?.snapshot()
        let duration = phase?.elapsed ?? started.duration(to: .now)
        let analysis = phase.flatMap { RunAnalysis($0) }
        let sorted = bricks.sorted()
        let output = options.output
        if output.tsv {
            writeOutput(endRow(incomplete: incomplete, reason: reason, duration: duration, analysis: analysis))
            return
        }
        if output.showsChatter { writeOutput("\n") }
        writeOutput(incomplete ? "Ergebnis unvollständig (\(reason))\n" : "Ergebnis vollständig\n")
        writeOutput("Ziegel: \(sorted.count.formatted(.number))\n")
        if output.isVerbose, let tripletCount {
            writeOutput("Tripel: \(tripletCount.formatted(.number))\n")
        }
        if output.showsChatter {
            if let filterStatistics {
                writeOutput("Filter: \(FilterStatisticsText.summary(filterStatistics, for: path))\n")
            } else if let hint = FilterStatisticsText.unavailableHint(for: options.profile) {
                writeOutput("Filter: \(hint)\n")
            }
        }
        var durationLine = "Dauer: \(duration.formatted(RunDurationFormat.style))"
        if output.isVerbose, let phase {
            durationLine += " | Vorbereitung (\(path.preparationPhase)): \(RunDurationFormat.share(phase.preparationDuration, of: phase.elapsed))"
        } else if output.showsChatter, let analysis {
            durationLine += " · \(analysis.rateText) Kanten/s"
        }
        writeOutput(durationLine + "\n")
        guard output.showsChatter else { return }
        if output.isVerbose { writeAnalysis(phase) }
        for line in footer + (output.isVerbose ? verboseFooter : []) { writeOutput(line + "\n") }
        writeBricks(sorted, all: options.showAll)
    }

    /// Endzeile für `--tsv`: Ergebnis, Ziegel, Dauer und Rate, dazu Suchweg und Ausführungsparameter.
    private func endRow(incomplete: Bool, reason: String, duration: Duration,
                        analysis: RunAnalysis?) -> String {
        let profile = options.profile
        let configuration = options.configuration
        var table = CLITable(columns: [
            .init(title: "", key: "ergebnis"), .init(title: "", key: "ziegel"), .init(title: "", key: "dauer_s"),
            .init(title: "", key: "kanten_s"), .init(title: "", key: "tripel"), .init(title: "", key: "suchweg"),
            .init(title: "", key: "optionen"), .init(title: "", key: "bereiche"), .init(title: "", key: "min_c"),
            .init(title: "", key: "worker"), .init(title: "", key: "paketgroesse"), .init(title: "", key: "prioritaet"),
            .init(title: "", key: "profil"),
        ])
        table.rows = [[
            .text(incomplete ? reason : "vollständig"), .int(bricks.count), .seconds(duration.inSeconds),
            analysis.map { .int(Int($0.totalRate.rounded())) } ?? .empty, tripletCount.map { .int($0) } ?? .empty,
            .text(path.id), .text(CapabilityText.selectedOptions(profile)),
            .text(profile.run.ranges.map { "\($0.start)-\($0.end)" }.joined(separator: ",")),
            .int(profile.search.minEdge), .int(configuration.workers), .int(configuration.rangeSize),
            .text(configuration.priority.rawValue), .text(profile.name),
        ]]
        return table.render(tsv: true)
    }
}

/// Ziegel als `1.155 × 1.100 × 1.008`.
private func brickText(_ brick: Brick) -> String {
    "\(brick.a.formatted(.number)) × \(brick.b.formatted(.number)) × \(brick.c.formatted(.number))"
}

/// Ziegel ohne `--all` ab mehr als `2 * CLIOptions.briefBrickEnds` gekürzt auf die ersten und letzten `CLIOptions.briefBrickEnds`.
/// - Parameters:
///   - bricks: Sortierte Ziegel.
///   - all: Alle Ziegel ausgeben (`--all`).
private func writeBricks(_ bricks: [Brick], all: Bool) {
    let width = bricks.count.formatted(.number).count
    func line(_ index: Int) {
        let number = (index + 1).formatted(.number)
        writeOutput("  " + String(repeating: " ", count: width - number.count) + number + ". " + brickText(bricks[index]) + "\n")
    }
    guard !all, bricks.count > 2 * CLIOptions.briefBrickEnds else {
        bricks.indices.forEach(line)
        return
    }
    (0..<CLIOptions.briefBrickEnds).forEach(line)
    writeOutput("  … \((bricks.count - 2 * CLIOptions.briefBrickEnds).formatted(.number)) weitere (alle mit --all)\n")
    (bricks.count - CLIOptions.briefBrickEnds..<bricks.count).forEach(line)
}

/// Startblock im Standard: Lauf mit Profil, Suchweg und Rechner, dann Auswahl und Ausführung;
/// Add-ons nur bei Abweichung vom Standard. Mit `-v` die ausführliche Form, mit `-q` oder `--tsv` nichts.
/// - Parameters:
///   - title: „Suchlauf“ oder „Prüflauf“.
///   - options: Such- und Ausgabeoptionen.
///   - effective: Tatsächlich ausgeführte Konfiguration, falls sie vom Profil abweicht (Prüflauf).
private func writeStart(_ title: String, _ options: CLIOptions, effective: EulerCore.Configuration? = nil) {
    guard options.output.showsChatter else { return }
    guard !options.output.isVerbose else {
        writeOutput("\(title) startet\n")
        writeSettings(options, effective: effective)
        return
    }
    let profile = options.profile
    let host = RunRecord.Host.current
    let changed = CapabilityText.changedOptions(profile)
    writeOutput("\(title) „\(profile.name)“: \(CapabilityText.pathName(profile.search.algorithm, profile.search.mode))"
        + (changed.isEmpty ? "" : " \(changed)") + " · \(host.model), \(host.cores) Kerne\n")
    let run = effective.map { (edges: rangeText($0.edges), workers: $0.workers, size: $0.rangeSize, priority: $0.priority) }
        ?? (edges: profile.run.rangesText, workers: profile.run.workers, size: profile.run.rangeSize, priority: profile.run.priority)
    var parts = ["Auswahl a \(run.edges)"]
    if profile.search.minEdge != 1 { parts.append("c ab \(profile.search.minEdge.formatted(.number))") }
    parts.append("Worker \(run.workers.formatted(.number))")
    parts.append("Paketgröße \(run.size.formatted(.number))" + (options.tuned ? " (--tune)" : ""))
    if run.priority != .foreground { parts.append(run.priority.title) }
    if let limit = profile.run.timeLimit { parts.append("Zeitbudget \(TimeBudget.Format().format(limit))") }
    writeOutput(parts.joined(separator: " · ") + "\n")
    if profile.addOns != RunProfile.AddOns() {
        writeOutput(profile.addOns.enabled
            ? "Add-ons: \(AddOnCatalog.summary(AddOnCatalog.general, in: profile.addOns)), \(AddOnCatalog.summary(AddOnCatalog.path, in: profile.addOns))\n"
            : "Add-ons: aus\n")
    }
    if let hint = CapabilityText.ineffectiveHint(profile) {
        writeOutput("Hinweis: \(hint)\n")
    }
}

/// Gibt den Startblock aus: Einstellungen nach Suchweg, Lauf und Add-ons sowie den Rechner.
/// - Parameters:
///   - options: Such- und Ausgabeoptionen.
///   - effective: Tatsächlich ausgeführte Konfiguration, falls sie vom Profil abweicht (Prüflauf).
private func writeSettings(_ options: CLIOptions, effective: EulerCore.Configuration? = nil) {
    let profile = options.profile
    func onOff(_ value: Bool) -> String { value ? "an" : "aus" }
    writeOutput("Profil: \(profile.name)\n")
    writeOutput("Suchweg: \(CapabilityText.pathName(profile.search.algorithm, profile.search.mode)) | Optionen: \(CapabilityText.selectedOptions(profile))\n")
    let edges = profile.run.rangesText
    let minEdge = profile.search.minEdge == 1 ? "" : " | kleinste Kante ab \(profile.search.minEdge.formatted(.number))"
    let tuned = options.tuned ? " (--tune)" : ""
    let budget = profile.run.timeLimit.map { " | Zeitbudget: \(TimeBudget.Format().format($0))" } ?? ""
    if let effective {
        writeOutput("Lauf: größte Kante \(rangeText(effective.edges)) | Worker: \(effective.workers.formatted(.number))"
            + " | Paketgröße: \(effective.rangeSize.formatted(.number))\(tuned) | Priorität: \(effective.priority.title)\(budget)\n")
    } else {
        writeOutput("Lauf: größte Kante \(edges)\(minEdge) | Worker: \(profile.run.workers.formatted(.number)) | Paketgröße: \(profile.run.rangeSize.formatted(.number))\(tuned) | Priorität: \(profile.run.priority.title)\(budget)\n")
    }
    writeOutput("Add-ons: \(onOff(profile.addOns.enabled))\n"
        + "  allgemein: \(AddOnCatalog.summary(AddOnCatalog.general, in: profile.addOns))\n"
        + "  Suchweg: \(AddOnCatalog.summary(AddOnCatalog.path, in: profile.addOns))\n")
    if let hint = CapabilityText.ineffectiveHint(profile) {
        writeOutput("Hinweis: \(hint)\n")
    }
    writeOutput("Rechner: \(RunRecord.Host.current.summary)\n")
}

/// Rechenzeit der Bereiche eines abgelegten Laufs als Zeile für den Endblock.
/// - Parameters:
///   - run: Abgeschlossener Lauf.
///   - store: Ablage des Laufs.
/// - Returns: Zeile oder nil ohne erfasste Zeiten.
private func rangeTimesLine(_ run: RunRecord, store: SQLiteStore) -> String? {
    guard let times = try? store.rangeTimes(run: run.id) else { return nil }
    let style = RunDurationFormat.style
    return "Rechenzeit der Bereiche: \(times.count.formatted(.number)) Bereiche"
        + " | Summe \(Duration.seconds(times.total).formatted(style))"
        + " | längster \(Duration.seconds(times.longest).formatted(style))"
}

/// Anwendung und eingebetteter Core mit ihren jeweiligen Buildnummern und gemeinsamem Git-Stand,
/// wie im Info-Fenster der App; nur ein Debug-Build nennt seine Build-Konfiguration.
private var versionLine: String {
    let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
    let revision = EulerCore.gitRevision.map { ", \($0)" } ?? ""
    return "eulerziegel \(appVersion) (\(build)), Core \(EulerCore.version)\(revision)\(debugSuffix)"
}

/// „, Debug“ in Debug-Builds, sonst leer; Release bleibt ohne Zusatz, damit niemand rätselt.
private var debugSuffix: String {
    #if DEBUG
    ", Debug"
    #else
    ""
    #endif
}

/// Anwendungsversion, z. B. `0.44.0`.
private var appVersion: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
}

/// `--install` und `--uninstall` für das aufrufende Binary.
private func setUpCommandLine(install: Bool) -> Int {
    guard let executable = Bundle.main.executableURL?.resolvingSymlinksInPath() else {
        writeError("Fehler: Pfad der CLI unbekannt.\n")
        return 2
    }
    let environment = ProcessInfo.processInfo.environment
    // Wie übliche Werkzeuge der Befehlszeile folgt das Zuhause $HOME.
    let home = environment["HOME"].map { URL(filePath: $0, directoryHint: .isDirectory) }
        ?? FileManager.default.homeDirectoryForCurrentUser
    let setup = CommandLineSetup(home: home, executable: executable, environment: environment,
                                 manPage: ManPage.text(version: appVersion), completion: ZshCompletion.script)
    do {
        let report = install ? try setup.install() : setup.uninstall()
        writeOutput(report.lines.joined(separator: "\n") + "\n")
        return report.failed ? 1 : 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

private func writeOutput(_ message: String) {
    StatusLine.end()
    FileHandle.standardOutput.write(Data(message.utf8))
}

/// Zeigt die Manpage im Terminal formatiert mit `/usr/bin/man` an; `false`, wenn das nicht gelingt.
/// Umgeleitet (Datei, Pipe) gibt `--manpage` stattdessen den Quelltext im Format man(7) aus.
private func showManPage(_ text: String) -> Bool {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("eulerziegel-\(getpid()).1")
    defer { try? FileManager.default.removeItem(at: url) }
    do {
        try Data(text.utf8).write(to: url)
        let man = Process()
        man.executableURL = URL(fileURLWithPath: "/usr/bin/man")
        man.arguments = [url.path]
        try man.run()
        man.waitUntilExit()
        return man.terminationStatus == 0
    } catch {
        return false
    }
}

private func writeError(_ message: String) {
    StatusLine.end()
    FileHandle.standardError.write(Data(message.utf8))
}

/// Fortschrittszeile auf stderr. Im Terminal überschreibt sie sich an Ort und Stelle und
/// wird auf die Fensterbreite gekürzt; umgeleitet (Datei, Pipe) entsteht je Meldung eine Zeile.
/// Im Hintergrund (`bg`) entfällt sie, damit sie die Eingabezeile der Shell nicht überschreibt;
/// nach `fg` erscheint sie wieder. Jede andere Ausgabe schließt eine offene Zeile zuvor mit
/// einem Zeilenumbruch ab.
private enum StatusLine {
    static let isTerminal = isatty(STDERR_FILENO) == 1
    private static let isOpen = Mutex(false)

    /// Zeigt eine Statuszeile.
    static func show(_ line: String) {
        guard isTerminal else {
            writeError(line + "\n")
            return
        }
        // Vordergrund heißt: Die Prozessgruppe besitzt das Terminal.
        guard tcgetpgrp(STDERR_FILENO) == getpgrp() else { return }
        var window = winsize()
        let columns = ioctl(STDERR_FILENO, TIOCGWINSZ, &window) == 0 ? Int(window.ws_col) : 0
        let shown = columns > 1 && line.count >= columns ? String(line.prefix(columns - 1)) : line
        isOpen.withLock { $0 = true }
        // Wagenrücklauf und „Zeile löschen“ (ANSI EL 2), dann die neue Zeile ohne Umbruch.
        FileHandle.standardError.write(Data(("\r\u{1B}[2K" + shown).utf8))
    }

    /// Schließt eine offene Statuszeile ab, damit folgende Ausgaben darunter beginnen.
    static func end() {
        guard isOpen.withLock({ open in defer { open = false }; return open }) else { return }
        FileHandle.standardError.write(Data("\n".utf8))
    }
}

/// Pause und Fortsetzen eines CLI-Laufs per Signal, z. B. für Dauertests:
/// `kill -USR1 <pid>` pausiert an der nächsten Teilstückgrenze, `kill -USR2 <pid>` setzt fort.
/// Ctrl-Z (`SIGTSTP`) pausiert ebenso und hält den Prozess erst an (`SIGSTOP`), wenn die Pause
/// bestätigt und bei einer Datenbank alles gesichert ist (`pauseSaved`). So hält der angehaltene
/// Prozess keine Schreibtransaktion, und die Pause zählt nicht zur Laufzeit; `fg` oder `bg`
/// (`SIGCONT`) setzt fort. Ein zweites Ctrl-Z hält sofort an, auch mitten im Sichern. Anforderung, bestätigte Pause und Fortsetzen erscheinen je als eigene
/// Zeile auf stderr.
private final class PauseSignals: Sendable {
    let control = EulerCore.RunControl()
    private let sources: [any DispatchSourceSignal]
    private let watcher: Task<Void, Never>

    /// Stand einer Ctrl-Z-Pause.
    private struct Suspension {
        /// Nach bestätigter Pause anhalten.
        var pending = false
        /// Die Pause stammt von Ctrl-Z und endet mit `SIGCONT`; eine Pause per `USR1` bleibt bestehen.
        var ownsPause = false
        /// In der bestätigten Pause ist alles gesichert; ohne Datenbank von Anfang an.
        var saved = true
    }

    /// Gemeinsamer Ctrl-Z-Stand der Signalquellen, des Beobachters und von `pauseSaved()`.
    private final class SharedSuspension: Sendable {
        let state = Mutex(Suspension())
    }

    private let shared = SharedSuspension()

    /// - Parameter storesResults: Der Lauf sichert in eine Datenbank; Ctrl-Z wartet dann auf `pauseSaved()`.
    init(storesResults: Bool) {
        let control = control
        let suspension = shared
        signal(SIGUSR1, SIG_IGN)
        signal(SIGUSR2, SIG_IGN)
        signal(SIGTSTP, SIG_IGN)
        let pause = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .global())
        pause.setEventHandler {
            control.pause()
            writeError("Pause angefordert\n")
        }
        let resume = DispatchSource.makeSignalSource(signal: SIGUSR2, queue: .global())
        resume.setEventHandler {
            suspension.state.withLock { $0 = Suspension() }
            control.resume()
            writeError("Fortgesetzt\n")
        }
        let stop = DispatchSource.makeSignalSource(signal: SIGTSTP, queue: .global())
        stop.setEventHandler {
            enum Action { case request, afterSave, now }
            let action = suspension.state.withLock { state -> Action in
                // Zweites Ctrl-Z: sofort anhalten, auch mitten im Sichern.
                if state.pending {
                    state.pending = false
                    return .now
                }
                state.pending = true
                state.saved = !storesResults
                state.ownsPause = control.state == .running
                return state.ownsPause ? .request : .afterSave
            }
            switch action {
            case .request:
                control.pause()
                writeError("Pause angefordert (Ctrl-Z) – erneut Ctrl-Z hält sofort an\n")
            case .afterSave:
                writeError("Ctrl-Z: hält an, sobald gesichert ist – erneut Ctrl-Z hält sofort an\n")
            case .now:
                writeError("Angehalten – weiter mit fg, im Hintergrund mit bg\n")
                kill(getpid(), SIGSTOP)
            }
        }
        // SIGCONT setzt den Prozess in jedem Fall fort; hier endet nur die eigene Pause.
        let proceed = DispatchSource.makeSignalSource(signal: SIGCONT, queue: .global())
        proceed.setEventHandler {
            let owned = suspension.state.withLock { state in
                defer { state = Suspension() }
                return state.ownsPause
            }
            guard owned else { return }
            control.resume()
            writeError("Fortgesetzt\n")
        }
        sources = [pause, resume, stop, proceed]
        sources.forEach { $0.resume() }
        // Die Pause gilt erst, wenn alle vergebenen Teilstücke geliefert sind; angehalten wird
        // bei Ctrl-Z erst, wenn auch die Datenbank alles gesichert hat.
        watcher = Task {
            var paused = false
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(20)) } catch { return }
                let now = control.state == .paused
                if now && !paused { writeError("Pausiert\n") }
                paused = now
                guard now else { continue }
                let suspend = suspension.state.withLock { state in
                    guard state.pending, state.saved else { return false }
                    state.pending = false
                    return true
                }
                if suspend {
                    writeError("Gesichert und angehalten – weiter mit fg, im Hintergrund mit bg\n")
                    kill(getpid(), SIGSTOP)
                }
            }
        }
    }

    /// Meldet aus der Ablage, dass in der bestätigten Pause alles gesichert ist.
    func pauseSaved() {
        shared.state.withLock { $0.saved = true }
    }

    /// Hinweiszeile mit Prozesskennung für Skripte und Bedienung (`-v`).
    static var hint: String {
        "Pause: Ctrl-Z oder kill -USR1 \(getpid()) | fortsetzen: fg oder kill -USR2 \(getpid())\n"
    }

    /// Kurze Bedienzeile im Standard; die Signale nennt `--help`.
    static let shortHint = "Pause Ctrl-Z · Fortsetzen fg · Stop Ctrl-C\n"

    /// Beendet die Signalbeobachtung; danach gilt wieder die Standardbehandlung.
    func stop() {
        watcher.cancel()
        sources.forEach { $0.cancel() }
        signal(SIGUSR1, SIG_DFL)
        signal(SIGUSR2, SIG_DFL)
        signal(SIGTSTP, SIG_DFL)
    }
}

/// Bedienzeile vor dem Lauf auf stderr: mit `-v` samt Prozesskennung, mit `-q` oder `--tsv` keine.
private func writeHints(_ output: CLIOutputStyle) {
    guard output.showsChatter else { return }
    writeError(output.isVerbose ? PauseSignals.hint : PauseSignals.shortHint)
    writeOutput("\n")
}

/// Pausenstand für die Statuszeile, z. B. „Pause angefordert, noch 3 Teilstücke offen“.
/// Gezählt werden die vergebenen Teilstücke, auf die die Pause wartet; angefangene Pakete
/// bleiben über die Pause hinweg aktiv.
/// - Returns: nil, solange der Lauf nicht pausiert.
private func pauseText(_ control: EulerCore.RunControl) -> String? {
    switch control.state {
    case .running, .ended: return nil
    case .paused: return "Pausiert"
    case .requested:
        let open = control.outstandingChunks
        return "Pause angefordert, noch \(open) \(open == 1 ? "Teilstück" : "Teilstücke") offen"
    }
}

/// Kooperativer Abbruch per Ctrl-C (`SIGINT`) und `kill` (`SIGTERM`): Empfangenes wird gesichert
/// und der Lauf als abgebrochen abgeschlossen. Bei einem angehaltenen Job schickt die Shell mit
/// `kill %n` zusätzlich `SIGCONT`, damit der Abbruch ankommt.
private final class InterruptSignals {
    private let sources: [any DispatchSourceSignal]
    private let previous: [(number: Int32, handler: sig_t?)]

    /// - Parameter cancel: Bricht den laufenden Task ab.
    init(_ cancel: @escaping @Sendable () -> Void) {
        let numbers = [SIGINT, SIGTERM]
        previous = numbers.map { ($0, signal($0, SIG_IGN)) }
        sources = numbers.map { number in
            let source = DispatchSource.makeSignalSource(signal: number, queue: .global())
            source.setEventHandler(handler: cancel)
            source.resume()
            return source
        }
    }

    /// Beendet die Beobachtung und stellt die vorherige Behandlung wieder her.
    func stop() {
        sources.forEach { $0.cancel() }
        previous.forEach { signal($0.number, $0.handler) }
    }
}

/// Bereich als `von...bis` mit Tausendertrennung.
private func rangeText(_ range: ClosedRange<Edge>) -> String {
    "\(range.lowerBound.formatted(.number))...\(range.upperBound.formatted(.number))"
}

/// Listet die Reihen der Ablage mit Abdeckung und Prüfstand (`--series`): im Standard eine
/// Zeile je Reihe mit geprüften und abweichenden Kanten, mit `-v` die Prüfstufen einzeln und den
/// Anteil an der Kantengrenze; der Name steht hinten. `--tsv` liefert alle Spalten.
private func listSeries(_ options: CLIOptions) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try SQLiteStore(url: url)
        let series = try store.series()
        let output = options.output
        if output.showsChatter { writeOutput("Datenbank: \(url.path)\n") }
        guard !series.isEmpty || output.tsv else {
            writeOutput("Keine Reihen.\n")
            return 0
        }
        let detail = output.isVerbose || output.tsv
        var columns: [CLITable.Column] = [
            .init(title: "Nr.", key: "id", trailing: true), .init(title: "bis", key: "bis", trailing: true),
            .init(title: "abgedeckt", key: "abgedeckt", trailing: true), .init(title: "Lücken", key: "luecken", trailing: true),
            .init(title: "Ziegel", key: "ziegel", trailing: true), .init(title: "geprüft", key: "geprueft", trailing: true),
            .init(title: "abw.", key: "abweichend", trailing: true),
        ]
        if detail {
            columns += [.init(title: "offen", key: "offen", trailing: true), .init(title: "Anteil", key: "anteil", trailing: true),
                        .init(title: "selbst", key: "selbst", trailing: true), .init(title: "unabh.", key: "unabhaengig", trailing: true),
                        .init(title: "Ref.", key: "referenz", trailing: true), .init(title: "extern", key: "extern", trailing: true),
                        .init(title: "defekt", key: "pruefsumme_falsch", trailing: true)]
        }
        columns.append(.init(title: "Reihe", key: "reihe"))
        var table = CLITable(columns: columns)
        table.rows = series.map { item in
            var row: [CLITable.Cell] = [.int(Int(item.id)), item.upperEdge.map { .int($0) } ?? .empty, .int(item.edges),
                                        .int(item.gaps), .int(item.bricks), .int(item.checkedEdges), .int(item.mismatchedEdges)]
            if detail {
                row += [.int(item.openEdges), .share(item.maximumEdgeShare), .int(item.selfCheckedEdges), .int(item.independentEdges),
                        .int(item.referenceEdges), .int(item.externalEdges), .int(item.damagedRanges)]
            }
            return row + [.text(item.name)]
        }
        writeOutput(table.render(tsv: output.tsv, width: output.tsv ? nil : CLITable.terminalWidth))
        if !output.tsv {
            for item in series where item.damagedRanges > 0 {
                writeOutput("Reihe \(item.id): Prüfsumme falsch in \(item.damagedRanges.formatted(.number)) Bereichen\n")
            }
        }
        return 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Gleicht eine Reihe mit einer veröffentlichten Ziegelliste ab (`--external`) und legt das
/// Ergebnis je abgedecktem Stück ab. Ohne `--ranges` gilt die Liste von der Untergrenze der
/// Reihe bis zu ihrer größten Kante als vollständig.
/// - Returns: 0 bei Übereinstimmung, 1 bei Abweichung, 2 bei Fehlern.
private func compareExternal(_ options: CLIOptions, _ external: CLIOptions.ExternalComparison) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try SQLiteStore(url: url)
        guard let series = try store.series(external.series) else {
            writeError("Fehler: Reihe \(external.series) nicht gefunden (--series listet die Reihen).\n")
            return 2
        }
        let file = URL(fileURLWithPath: external.listPath)
        let (list, nonPrimitive) = try BrickList.parse(String(contentsOf: file, encoding: .utf8))
        guard let last = list.last else {
            writeError("Fehler: Die Liste \(external.listPath) enthält keine primitiven Ziegel.\n")
            return 2
        }
        let edges: ClosedRange<Edge>
        if options.hasExplicitRange {
            let ranges = options.profile.run.ranges
            guard ranges.count == 1, let range = ranges.first else {
                writeError("Fehler: --external erwartet genau einen Bereich in --ranges.\n")
                return 2
            }
            edges = range.start...range.end
        } else {
            edges = series.lowerEdge...max(series.lowerEdge, last.a)
        }
        let modified = try file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        let asOf = external.asOf ?? modified.map { $0.formatted(.iso8601.year().month().day()) } ?? "unbekannt"
        let result = try store.compareExternal(series: series, list: list, edges: edges, source: external.source, asOf: asOf)
        writeOutput("Datenbank: \(url.path)\nReihe: \(series.id) | \(series.name)\n"
            + "Liste: \(external.listPath) | \(list.count.formatted(.number)) primitive Ziegel"
            + (nonPrimitive > 0 ? ", \(nonPrimitive.formatted(.number)) Vielfache übersprungen" : "")
            + " | Quelle: \(external.source) | Stand: \(asOf)\n")
        for check in result.checks {
            writeOutput("\(check.isMatch ? "✓" : "✗") \(check.edges.lowerBound)-\(check.edges.upperBound)"
                + " | Liste: \(check.listed.formatted(.number)) | gespeichert: \(check.stored.formatted(.number))"
                + " | fehlend: \(check.missing.count.formatted(.number)) | überzählig: \(check.extra.count.formatted(.number))\n")
            for brick in check.missing.prefix(10) { writeOutput("  fehlt: \(brick)\n") }
            for brick in check.extra.prefix(10) { writeOutput("  überzählig: \(brick)\n") }
        }
        if !result.uncovered.isEmpty {
            writeOutput("Nicht abgedeckt, nicht verglichen: "
                + RunProfile.EdgeRangeListFormat().format(result.uncovered.map { .init(start: $0.lowerBound, end: $0.upperBound) }) + "\n")
        }
        return result.checks.allSatisfy(\.isMatch) ? 0 : 1
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Schreibt eine Testreferenz (`--export`): die Ziegel einer Reihe in einem Bereich, in dem jede
/// Kante mindestens unabhängig bestätigt ist, mit Kopf und Prüfsumme. Ohne `--ranges` gilt die
/// Reihe von ihrer Untergrenze bis zur größten gesicherten Kante. Eine vorhandene Datei bleibt.
private func exportTestReference(_ options: CLIOptions, series reference: String, to path: String) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try SQLiteStore(url: url)
        guard let series = try store.series(reference), let upper = series.upperEdge else {
            writeError("Fehler: Reihe \(reference) nicht gefunden oder leer (--series listet die Reihen).\n")
            return 2
        }
        var edges = series.lowerEdge...upper
        if options.hasExplicitRange {
            let ranges = options.profile.run.ranges
            guard ranges.count == 1, let range = ranges.first else {
                writeError("Fehler: --export erwartet genau einen Bereich in --ranges.\n")
                return 2
            }
            edges = range.start...range.end
        }
        let destination = URL(fileURLWithPath: path)
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            writeError("Fehler: \(path) existiert bereits.\n")
            return 2
        }
        let testReference = try store.testReference(series: series, edges: edges)
        let origin = "\(Date.now.formatted(.iso8601.year().month().day())) mit \(versionLine)"
        try BrickList.format(testReference, origin: origin).write(to: destination, atomically: true, encoding: .utf8)
        writeOutput("Testreferenz: \(path) | \(series.name) | \(edges.lowerBound)-\(edges.upperBound)"
            + " | \(testReference.bricks.count.formatted(.number)) Ziegel | Stufe: \(testReference.state)\n")
        return 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Listet die Lücken einer Reihe (`--gaps`): Kopfzeile mit Anzahl und offenen Kanten, dann die
/// Bereiche im Format von `--ranges`, z. B. für `--continue <Reihe> --ranges …`.
private func listGaps(_ options: CLIOptions, series reference: String) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try SQLiteStore(url: url)
        guard let series = try store.series(reference) else {
            writeError("Fehler: Reihe \(reference) nicht gefunden (--series listet die Reihen).\n")
            return 2
        }
        let gaps = try store.gaps(series: series)
        let upper = series.upperEdge.map { $0.formatted(.number) } ?? "–"
        writeOutput("Datenbank: \(url.path)\nReihe: \(series.id) | \(series.name) | bis \(upper)"
            + " | Lücken: \(gaps.count.formatted(.number)) (\(series.openEdges.formatted(.number)) Kanten offen)\n")
        if !gaps.isEmpty {
            writeOutput(RunProfile.EdgeRangeListFormat().format(gaps.map { .init(start: $0.lowerBound, end: $0.upperBound) }) + "\n")
        }
        return 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Zeigt den gesamten Bestand und beschränkt nur die Zählreihe auf die gewählte Reihe.
private func listStats(_ options: CLIOptions, target: CLIOptions.StatsTarget) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try SQLiteStore(url: url)
        let counts: SQLiteStore.CountSeries
        let title: String
        let emptyMessage: String
        let lowerEdge: Int
        switch target {
        case .all:
            counts = try store.countAll()
            title = "Alle Ziegel (größte vollständige Reihe ab 1)"
            emptyMessage = "Keine Reihe ab 1 ist ab ihrer Untergrenze abgedeckt."
            lowerEdge = 1
        case .series(let reference):
            guard let series = try store.series(reference) else {
                writeError("Fehler: Reihe \(reference) nicht gefunden (--series listet die Reihen).\n")
                return 2
            }
            counts = try store.countSeries(series: series)
            title = "Reihe: \(series.id) | \(series.name)"
            emptyMessage = "Die Reihe ist ab ihrer Untergrenze nicht abgedeckt."
            lowerEdge = series.lowerEdge
        }

        if options.output.tsv {
            var table = CLITable(columns: [.init(title: "", key: "a_max"), .init(title: "", key: "ziegel")])
            table.rows = counts.points.map { [.int($0.edge), .int($0.count)] }
            writeOutput(table.render(tsv: true))
            return 0
        }
        let series = try store.series()
        let runs = try store.runs()
        let checkRuns = runs.count { $0.checkedSeries != nil }
        let checkedEdges = series.reduce(0) { $0 + $1.checkedEdges }
        let limit = counts.complete.map { $0.formatted(.number) } ?? "–"
        let space = try store.fileSpace()
        writeOutput("""
            Datenbank: \(url.path)
            Schemaversion: \(SQLiteStore.schemaVersion.formatted(.number))
            Datei: \(space.bytes.formatted(.byteCount(style: .file))), davon frei \(space.freeBytes.formatted(.byteCount(style: .file))) (\(space.freeShare.formatted(.percent.precision(.fractionLength(0)))))\n\n
            """)
        // Erst ab einem Viertel freien Platzes, sonst wäre der Hinweis Rauschen.
        if space.freeShare >= 0.25 {
            writeOutput("""
                Hinweis: Die Datei lässt sich verkleinern. Bei geschlossener App und CLI:
                  sqlite3 "\(url.path)" "VACUUM INTO '\(url.deletingPathExtension().path)-kompakt.sqlite'"
                  Die kompakte Kopie prüfen, dann das Original ersetzen (siehe docs/Ergebnisablage.md).\n\n
                """)
        }
        writeOutput("""
            Bestand
            Reihen: \(series.count.formatted(.number))
            Verschiedene primitive Ziegel: \(try store.brickCount().formatted(.number))
            Läufe insgesamt: \(runs.count.formatted(.number))
            Davon Prüfläufe: \(checkRuns.formatted(.number))
            Übereinstimmende Kanten: \(checkedEdges.formatted(.number))

            Zählreihe
            \(title) | vollständig bis \(limit)

            """)
        if lowerEdge > 1 {
            writeOutput("Hinweis: Untergrenze \(lowerEdge.formatted(.number)); gezählt werden nur Ziegel mit c ≥ \(lowerEdge.formatted(.number)).\n")
        }
        guard !counts.points.isEmpty else {
            writeOutput("Keine Zählreihe: \(emptyMessage)\n")
            return 0
        }
        var table = CLITable(columns: [.init(title: "a ≤ X", key: "a_max", trailing: true),
                                       .init(title: "Ziegel", key: "ziegel", trailing: true)])
        table.rows = counts.points.map { [.int($0.edge), .int($0.count)] }
        writeOutput(table.render(tsv: false))
        return 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Sichert die Ablage in eine neue Datei (`--backup`) und nennt den gesicherten Bestand.
private func backup(_ options: CLIOptions, to path: String) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let destination = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        try SQLiteStore(url: url).backup(to: destination)
        let copy = try SQLiteStore(url: destination)
        writeOutput("Datenbank: \(url.path)\nGesichert nach: \(destination.path) | Reihen: \(try copy.series().count.formatted(.number))"
            + " | Läufe: \(try copy.runs().count.formatted(.number)) | Ziegel: \(try copy.brickCount().formatted(.number))\n")
        return 0
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Zählt Prüfergebnisse und meldet Abweichungen sofort.
private actor CheckTally {
    private(set) var matched = 0
    private(set) var mismatched = 0

    func accept(_ check: CheckResult) {
        guard !check.isMatch else {
            matched += 1
            return
        }
        mismatched += 1
        writeOutput("Abweichung \(rangeText(check.edges)): Bestand \(check.stored.formatted(.number))"
            + " | fehlend \(check.missing.count.formatted(.number)) | überzählig \(check.extra.count.formatted(.number))\n")
        for (label, bricks) in [("fehlend", check.missing), ("überzählig", check.extra)] {
            for brick in bricks {
                writeOutput("  \(label): \(brickText(brick))\n")
            }
        }
    }

    func summary() -> String {
        "Prüfung: \((matched + mismatched).formatted(.number)) Pakete, \(matched.formatted(.number)) übereinstimmend,"
            + " \(mismatched.formatted(.number)) abweichend"
    }
}

/// Prüft eine abgelegte Reihe mit dem Suchweg der Suchargumente (`--check`).
/// - Returns: 0 bei Übereinstimmung, 1 bei Abweichung, 2 bei Fehler, 130 bei Abbruch.
private func runCheck(_ options: CLIOptions) async -> Int {
    let check: StoredCheck
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        check = try StoredCheck(store: try SQLiteStore(url: url), reference: options.checkSeries ?? "",
                                checker: options.configuration, recheck: options.recheck,
                                within: options.hasExplicitRange ? options.configuration.selection : nil)
        writeStart("Prüflauf", options, effective: check.configuration)
        if options.output.showsChatter {
            if options.output.isVerbose { writeOutput("Datenbank: \(url.path)\n") }
            let span = check.configuration.map { " (\(rangeText($0.edges)))" } ?? ""
            let count = check.ranges.count
            writeOutput("Geprüfte Reihe: \(check.series.id) | \(check.series.name) | zu prüfen: \(count.formatted(.number))"
                + " \(count == 1 ? "Bereich" : "Bereiche")\(span)\n")
            if check.isSelfCheck {
                writeOutput("Hinweis: Prüfverfahren entspricht der Reihe; keine unabhängige Prüfung.\n")
            }
        }
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
    guard let configuration = check.configuration else {
        writeOutput("Nichts zu prüfen.\n")
        return 0
    }
    let tally = CheckTally()
    let phaseProgress = options.profile.collectsProgress ? EulerCore.Progress(configuration: configuration) : nil
    let addOns = options.profile.coreAddOns(progress: phaseProgress)
    let signals = PauseSignals(storesResults: true)
    defer { signals.stop() }
    let observer = Task {
        guard let phaseProgress, options.output.showsChatter else { return }
        while !Task.isCancelled {
            let requested = signals.control.state == .requested
            do { try await Task.sleep(for: requested ? .milliseconds(100) : .seconds(1)) } catch { return }
            let snapshot = phaseProgress.snapshot()
            let pause = pauseText(signals.control).map { "\($0) | " } ?? ""
            if let analysis = RunAnalysis(snapshot),
               let remaining = analysis.remainingText {
                StatusLine.show("Prüfung | \(pause)Pakete \(snapshot.completedRanges)/\(snapshot.totalRanges) | \(analysis.rateText) Kanten/s · noch ca. \(remaining)")
            } else if !pause.isEmpty {
                StatusLine.show("Prüfung | \(pause)Pakete \(snapshot.completedRanges)/\(snapshot.totalRanges)")
            }
        }
    }
    defer {
        observer.cancel()
        if options.output.isVerbose { writeAnalysis(phaseProgress?.snapshot()) }
    }
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled],
                                                         reason: "EulerZiegel-Prüflauf")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    writeHints(options.output)
    let task = Task {
        try await check.run(profileName: options.profile.name, addOns: addOns, control: signals.control,
                            pauseSaved: { signals.pauseSaved() }) {
            await tally.accept($0)
        }
    }
    let interrupt = InterruptSignals { task.cancel() }
    defer { interrupt.stop() }
    // Das Zeitbudget endet wie Ctrl-C; Pausen zählen nicht.
    let budget = Task { () -> Bool in
        guard let limit = options.profile.run.timeLimit,
              await TimeBudget.wait(seconds: limit, control: signals.control) else { return false }
        task.cancel()
        return true
    }
    let result = await task.result
    budget.cancel()
    let budgetReached = await budget.value
    do {
        let run = try result.get()
        writeOutput("\(await tally.summary())\n")
        if let seconds = run?.seconds {
            writeOutput("Dauer: \(Duration.seconds(seconds).formatted(RunDurationFormat.style))\n")
        }
        if options.output.isVerbose, let run, let line = rangeTimesLine(run, store: check.store) { writeOutput(line + "\n") }
        return await tally.mismatched == 0 ? 0 : 1
    } catch is CancellationError where budgetReached {
        writeOutput("\nZeitbudget erreicht, Prüfung unvollständig; \(await tally.summary())\n")
        return 3
    } catch is CancellationError {
        writeOutput("\nPrüfung abgebrochen; \(await tally.summary())\n")
        return 130
    } catch {
        writeOutput("\(await tally.summary())\n")
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
}

/// Führt einen CLI-Lauf mit Live-Ausgabe und kooperativem Abbruch aus.
struct CLIController {
    static func run() async -> Int {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments.contains("--help") {
            writeOutput(versionLine + "\n\n" + CLIOptionTable.help)
            return 0
        }
        if arguments.contains("--version") {
            writeOutput(versionLine + "\n")
            return 0
        }
        if let index = arguments.firstIndex(of: "--completion") {
            guard arguments.dropFirst(index + 1).first == "zsh" else {
                writeError("Fehler: --completion erwartet zsh.\n")
                return 2
            }
            writeOutput(ZshCompletion.script)
            return 0
        }
        if arguments.contains("--manpage") {
            let text = ManPage.text(version: appVersion)
            if isatty(STDOUT_FILENO) != 1 || !showManPage(text) { writeOutput(text) }
            return 0
        }
        if arguments.contains("--install") || arguments.contains("--uninstall") {
            return setUpCommandLine(install: arguments.contains("--install"))
        }
        if arguments.contains("--capabilities") {
            let verbose = arguments.contains("-v") || arguments.contains("--verbose")
            writeOutput(CLITable.capabilities(CLIOutputStyle(level: verbose ? .verbose : .normal, tsv: arguments.contains("--tsv"))))
            return 0
        }
        var parsed: CLIOptions
        do {
            parsed = try CLIOptions.parse(arguments)
        } catch {
            writeError("Fehler: \(error.localizedDescription)\nHilfe: eulerziegel --help\n")
            return 2
        }

        if let reference = parsed.gapsSeries { return listGaps(parsed, series: reference) }
        if let external = parsed.external { return compareExternal(parsed, external) }
        if let export = parsed.export { return exportTestReference(parsed, series: export.series, to: export.listPath) }
        if let target = parsed.stats { return listStats(parsed, target: target) }
        if let backupPath = parsed.backupPath { return backup(parsed, to: backupPath) }
        if parsed.listSeries { return listSeries(parsed) }
        if parsed.checkSeries != nil { return await runCheck(parsed) }
        if let reference = parsed.continueSeries {
            do {
                let store = try SQLiteStore(url: try StoreLocation.resolve(path: parsed.storePath))
                guard let series = try store.series(reference) else {
                    writeError("Fehler: Reihe \(reference) nicht gefunden (--series listet die Reihen).\n")
                    return 2
                }
                parsed = try parsed.continuing(series, profileName: store.latestSearchProfileName(series: series))
            } catch {
                writeError("Fehler: \(error.localizedDescription)\n")
                return 2
            }
        }
        let options = parsed

        let output = options.output
        writeStart("Suchlauf", options)
        var storedSearch: StoredSearch?
        if options.usesStore {
            do {
                let url = try StoreLocation.resolve(path: options.storePath)
                let stored = try StoredSearch(url: url, configuration: options.configuration)
                if output.isVerbose {
                    writeOutput("Datenbank: \(url.path) | Reihe: \(options.configuration.contract.series)\n")
                    writeOutput("Abdeckung: \(stored.coverage.ranges.count.formatted(.number)) Bereiche"
                        + " | fehlend: \(stored.missing.isEmpty ? "nichts" : stored.missing.map { "\($0.lowerBound.formatted(.number))...\($0.upperBound.formatted(.number))" }.joined(separator: ", "))\n")
                } else if output.showsChatter {
                    let open = stored.missing.reduce(0) { $0 + $1.count }
                    writeOutput("Datenbank: \(url.lastPathComponent) · zu rechnen \(open.formatted(.number)) Kanten"
                        + " in \(stored.missing.count.formatted(.number)) \(stored.missing.count == 1 ? "Bereich" : "Bereichen")\n")
                }
                guard stored.remaining != nil else {
                    writeOutput(stored.isReservedElsewhere
                        ? "Fehlende Bereiche rechnet gerade ein anderer Lauf; nichts zu rechnen.\n"
                        : "Datenbank vollständig; nichts zu rechnen.\n")
                    return 0
                }
                storedSearch = stored
            } catch {
                writeError("Fehler: \(error.localizedDescription)\n")
                return 2
            }
        }
        let progress = CLIProgress(options: options)
        // Kein Ruhezustand bei Untätigkeit, solange gerechnet wird.
        let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled],
                                                             reason: "EulerZiegel-Suchlauf")
        defer { ProcessInfo.processInfo.endActivity(activity) }
        let signals = PauseSignals(storesResults: storedSearch != nil)
        defer { signals.stop() }
        writeHints(output)
        let search = Task { () async throws -> (footer: [String], verbose: [String]) in
            // Mit Ablage nur die fehlenden Bereiche; der Fortschritt zählt dann genau diese.
            let configuration = storedSearch?.remaining ?? options.configuration
            let phaseProgress = options.profile.collectsProgress ? EulerCore.Progress(configuration: configuration) : nil
            if let phaseProgress { await progress.setProgress(phaseProgress) }
            let addOns = options.profile.coreAddOns(progress: phaseProgress)
            if let stored = storedSearch {
                let run = try await stored.run(profileName: options.profile.name, addOns: addOns,
                                               control: signals.control,
                                               pauseSaved: { signals.pauseSaved() }) { batch in
                    await progress.accept(batch)
                }
                // Zählwerte aus SQL, ohne Ziegel und Bereiche der Reihe zu laden.
                let series = try stored.store.series(stored.configuration.contract.series)
                let total = series?.bricks ?? 0
                let ranges = series?.ranges ?? 0
                let footer = ["Datenbank: \(total.formatted(.number)) primitive Ziegel in \(ranges.formatted(.number))"
                              + " \(ranges == 1 ? "Bereich" : "Bereichen") der Reihe"]
                return (footer, run.flatMap { rangeTimesLine($0, store: stored.store) }.map { [$0] } ?? [])
            }
            try await EulerCore.forEachBatch(configuration, addOns: addOns, control: signals.control) { batch in
                await progress.accept(batch)
            }
            try Task.checkCancellation()
            return ([], [])
        }
        let interrupt = InterruptSignals { search.cancel() }
        // Das Zeitbudget endet wie Ctrl-C; Pausen zählen nicht.
        let budget = Task { () -> Bool in
            guard let limit = options.profile.run.timeLimit,
                  await TimeBudget.wait(seconds: limit, control: signals.control) else { return false }
            search.cancel()
            return true
        }
        let timer = Task {
            guard options.profile.collectsProgress, output.showsChatter else { return }
            while !Task.isCancelled {
                await progress.status(control: signals.control)
                // Während einer angeforderten Pause zählt die Zeile die offenen Pakete zügig herunter.
                let pause = signals.control.state == .requested
                do { try await Task.sleep(for: pause ? .milliseconds(100) : .seconds(1)) } catch { return }
            }
        }
        defer { interrupt.stop() }

        let result = await search.result
        budget.cancel()
        let budgetReached = await budget.value
        timer.cancel()
        await timer.value
        if options.profile.collectsProgress, output.showsChatter { await progress.status() }
        switch result {
        case .success(let footer):
            await progress.finish(incomplete: false, footer: footer.footer, verboseFooter: footer.verbose)
            return 0
        case .failure(is CancellationError) where budgetReached:
            await progress.finish(incomplete: true, reason: "Zeitbudget erreicht")
            return 3
        case .failure(is CancellationError):
            await progress.finish(incomplete: true)
            return 130
        case .failure(let error):
            await progress.finish(incomplete: true, reason: "Fehler")
            writeError("Fehler: \(error.localizedDescription)\n")
            return 2
        }
    }
}
