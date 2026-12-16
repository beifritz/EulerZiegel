import Darwin
import Dispatch
import EulerZiegelCore
import Foundation

/// Sammelt Teilresultate und schreibt die laufende Terminalausgabe.
private actor CLIProgress {
    private let options: CLIOptions
    private let path: BrickSearchPath
    private let started = ContinuousClock.now
    private var bricks: [Brick] = []
    /// Summe der gelieferten Tripelzahlen; nil, solange kein Bereich eine Zählung liefert.
    private var tripletCount: Int?
    private var filterStatistics: BrickSearchFilterStatistics?
    private var phaseProgress: BrickSearchProgress?

    init(options: CLIOptions) {
        self.options = options
        self.path = options.configuration.path
    }

    func setProgress(_ progress: BrickSearchProgress) {
        phaseProgress = progress
    }

    func accept(_ batch: BrickSearchBatch) {
        if let count = batch.tripletCount { tripletCount = (tripletCount ?? 0) + count }
        if let statistics = batch.filterStatistics {
            filterStatistics = (filterStatistics ?? BrickSearchFilterStatistics()) + statistics
        }
        bricks.append(contentsOf: batch.bricks)
    }

    func status() {
        let phase = phaseProgress?.snapshot()
        let elapsed = phase?.elapsed ?? started.duration(to: .now)
        var counts = "Ziegel: \(bricks.count.formatted(.number)) | Laufzeit: \(elapsed.formatted(RunDurationFormat.style))"
        if let filterStatistics, let progress = FilterStatisticsText.progress(filterStatistics, for: path) {
            counts += " | Filter: \(progress)"
        }
        var line: String
        if let phase {
            let preparation = path.preparationPhase
            let areas = "Bereiche: \(phase.completedRanges)/\(phase.totalRanges)"
            if phase.isPreparing {
                line = "Vorbereitung (\(preparation)): \(RunDurationFormat.share(phase.preparationDuration, of: phase.elapsed)) | \(areas) | \(counts)"
            } else if let duration = phase.searchDuration {
                let fraction = phase.searchFraction.formatted(.percent.precision(.fractionLength(0)))
                line = "\(path.searchPhase): \(fraction) | \(RunDurationFormat.share(duration, of: phase.elapsed)) | \(areas) | \(counts)"
            } else {
                line = "Vorbereitung | \(areas) | \(counts)"
            }
        } else {
            line = "Vorbereitung | \(counts)"
        }
        writeError(line + "\n")
    }

    func finish(incomplete: Bool, reason: String = "abgebrochen") {
        let duration = phaseProgress?.snapshot().elapsed ?? started.duration(to: .now)
        let sorted = bricks.sorted()
        writeOutput(incomplete ? "\nErgebnis unvollständig (\(reason))\n" : "\nErgebnis vollständig\n")
        writeSettings(options)
        if let tripletCount {
            writeOutput("Tripel: \(tripletCount.formatted(.number))\n")
        }
        if let filterStatistics {
            writeOutput("Filter: \(FilterStatisticsText.summary(filterStatistics, for: path))\n")
        } else if let hint = FilterStatisticsText.unavailableHint(for: options.profile) {
            writeOutput("Filter: \(hint)\n")
        }
        writeOutput("Euler-Bricks: \(sorted.count.formatted(.number))\n")
        writeOutput("Dauer: \(duration.formatted(RunDurationFormat.style))\n")
        for brick in options.showAll ? sorted[...] : sorted.prefix(3) {
            writeOutput("  Brick(a: \(brick.a.formatted(.number)), b: \(brick.b.formatted(.number)), c: \(brick.c.formatted(.number)))\n")
        }
    }
}

/// Gibt die Einstellungen vor und nach der Suche gegliedert nach Suchweg, Lauf und Add-ons aus.
private func writeSettings(_ options: CLIOptions) {
    let profile = options.profile
    func onOff(_ value: Bool) -> String { value ? "an" : "aus" }
    writeOutput("Profil: \(profile.name)\n")
    writeOutput("Suchweg: \(CapabilityText.pathName(profile.search.algorithm, profile.search.mode)) | Optionen: \(CapabilityText.selectedOptions(profile))\n")
    let edges = profile.run.rangesText
    let minEdge = profile.run.minEdge == 1 ? "" : " | kleinste Kante ab \(profile.run.minEdge.formatted(.number))"
    writeOutput("Lauf: größte Kante \(edges)\(minEdge) | Worker: \(profile.run.workers.formatted(.number)) | Bereichsgröße: \(profile.run.rangeSize.formatted(.number))\n")
    writeOutput("Add-ons: \(onOff(profile.addOns.enabled))"
        + " | allgemein: \(AddOnCatalog.summary(AddOnCatalog.general, in: profile.addOns))"
        + " | Suchweg: \(AddOnCatalog.summary(AddOnCatalog.path, in: profile.addOns))\n")
    if let hint = CapabilityText.ineffectiveHint(profile) {
        writeOutput("Hinweis: \(hint)\n")
    }
}

/// Gibt Rechner und Bereichszeiten eines abgelegten Laufs aus.
/// - Parameters:
///   - run: Abgeschlossener Lauf.
///   - store: Ablage des Laufs.
private func writeRunDetails(_ run: BrickSearchRun, store: BrickStoreSQLite) {
    if let host = run.host {
        writeOutput("Rechner: \(host.summary)\n")
    }
    if let times = try? store.rangeTimes(run: run.id) {
        let style = RunDurationFormat.style
        writeOutput("Rechenzeit der Bereiche: \(times.count.formatted(.number)) Bereiche"
            + " | Summe \(Duration.seconds(times.total).formatted(style))"
            + " | längster \(Duration.seconds(times.longest).formatted(style))\n")
    }
}

/// Gruppierte Kurzhilfe der Argumente.
private let usage = """
    Verwendung: eulerziegel [Optionen] | --profile <Datei.json> [Ausgabe- und Add-on-Optionen]
      Suchweg:              --algo \(BrickSearchAlgorithm.allCases.map(\.rawValue).joined(separator: "|"))  --mode \(BrickSearchMode.allCases.map(\.rawValue).joined(separator: "|"))
                            (Standard \(BrickSearchConfiguration.defaultAlgorithm.rawValue)/\(BrickSearchConfiguration.defaultMode.rawValue); ohne --mode der bevorzugte Weg: \(BrickSearchAlgorithm.allCases.map { "\($0.rawValue) \($0.preferredMode.rawValue)" }.joined(separator: ", ")))
                            --option <Achse>=<Wert> (mehrfach; Achsen je Suchweg: --capabilities)
      Lauf:                 --ranges <von>-<bis>,… (Bereiche der größten Kante a, z. B. 1-1000000)
                            --min-edge <Int> (kleinste Kante c, Standard 1; bildet eine eigene Reihe)
                            --workers <Int>  --range-size <Int>
      Ablage:               --store [<Datei.sqlite>] (primitive Ziegel ablegen, nur fehlende Bereiche rechnen;
                            ohne Pfad die zentrale Datenbank ~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite bzw. $\(StoreLocation.environmentKey))
                            --check <id|Name> (Reihe mit dem Suchweg der Suchargumente nachrechnen und vergleichen)
                            --recheck (mit --check auch bestandene Bereiche erneut prüfen, z. B. für Wiederholungsmessungen)
                            --series (Reihen der Ablage auflisten)
      Add-ons allgemein:    --add-ons on|off  \(AddOnCatalog.helpLine(AddOnCatalog.general))
      Add-ons des Suchwegs: \(AddOnCatalog.helpLine(AddOnCatalog.path))
      Ausgabe:              --all  --help  --capabilities (Fähigkeiten je Suchweg)

    """

private func writeOutput(_ message: String) {
    FileHandle.standardOutput.write(Data(message.utf8))
}

private func writeError(_ message: String) {
    FileHandle.standardError.write(Data(message.utf8))
}

/// Bereich als `von...bis` mit Tausendertrennung.
private func rangeText(_ range: ClosedRange<Edge>) -> String {
    "\(range.lowerBound.formatted(.number))...\(range.upperBound.formatted(.number))"
}

/// Listet die Reihen der Ablage mit Abdeckung und Prüfstand (`--series`).
private func listSeries(_ options: CLIOptions) -> Int {
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        let store = try BrickStoreSQLite(url: url)
        let series = try store.series()
        writeOutput("Ablage: \(url.path)\n")
        guard !series.isEmpty else {
            writeOutput("Keine Reihen.\n")
            return 0
        }
        for item in series {
            let upper = item.upperEdge.map { $0.formatted(.number) } ?? "–"
            writeOutput("\(item.id) | \(item.name) | bis \(upper) | Bereiche: \(item.ranges.formatted(.number))"
                + " | Ziegel: \(item.bricks.formatted(.number)) | geprüft: \(item.checkedRanges.formatted(.number))\n")
        }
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

    func accept(_ check: BrickSearchCheck) {
        guard !check.isMatch else {
            matched += 1
            return
        }
        mismatched += 1
        writeOutput("Abweichung \(rangeText(check.edges)): Bestand \(check.stored.formatted(.number))"
            + " | fehlend \(check.missing.count.formatted(.number)) | überzählig \(check.extra.count.formatted(.number))\n")
        for (label, bricks) in [("fehlend", check.missing), ("überzählig", check.extra)] {
            for brick in bricks {
                writeOutput("  \(label): Brick(a: \(brick.a.formatted(.number)), b: \(brick.b.formatted(.number)), c: \(brick.c.formatted(.number)))\n")
            }
        }
    }

    func summary() -> String {
        "Prüfung: \((matched + mismatched).formatted(.number)) Bereiche, \(matched.formatted(.number)) übereinstimmend,"
            + " \(mismatched.formatted(.number)) abweichend"
    }
}

/// Prüft eine abgelegte Reihe mit dem Suchweg der Suchargumente (`--check`).
/// - Returns: 0 bei Übereinstimmung, 1 bei Abweichung, 2 bei Fehler, 130 bei Abbruch.
private func runCheck(_ options: CLIOptions) async -> Int {
    let check: StoredCheck
    do {
        let url = try StoreLocation.resolve(path: options.storePath)
        check = try StoredCheck(store: try BrickStoreSQLite(url: url), reference: options.checkSeries ?? "",
                                checker: options.configuration, recheck: options.recheck,
                                within: options.hasExplicitRange ? options.configuration.selection : nil)
        writeOutput("Prüflauf startet\n")
        writeSettings(options)
        writeOutput("Ablage: \(url.path)\n")
        let span = check.configuration.map { " (\(rangeText($0.edges)))" } ?? ""
        writeOutput("Geprüfte Reihe: \(check.series.id) | \(check.series.name) | zu prüfen: \(check.ranges.count.formatted(.number)) Bereiche\(span)\n")
        if check.isSelfCheck {
            writeOutput("Hinweis: Prüfverfahren entspricht der Reihe; keine unabhängige Prüfung.\n")
        }
    } catch {
        writeError("Fehler: \(error.localizedDescription)\n")
        return 2
    }
    guard let configuration = check.configuration else {
        writeOutput("Nichts zu prüfen.\n")
        return 0
    }
    writeOutput("\n")
    let tally = CheckTally()
    let phaseProgress = options.profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
    let addOns = options.profile.coreAddOns(progress: phaseProgress)
    let task = Task {
        try await check.run(profileName: options.profile.name, addOns: addOns) { await tally.accept($0) }
    }
    let previousHandler = signal(SIGINT, SIG_IGN)
    let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .global())
    interrupt.setEventHandler { task.cancel() }
    interrupt.resume()
    defer {
        interrupt.cancel()
        signal(SIGINT, previousHandler)
    }
    do {
        let run = try await task.value
        writeOutput("\(await tally.summary())\n")
        if let seconds = run?.seconds {
            writeOutput("Dauer: \(Duration.seconds(seconds).formatted(RunDurationFormat.style))\n")
        }
        if let run { writeRunDetails(run, store: check.store) }
        return await tally.mismatched == 0 ? 0 : 1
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
            writeOutput(usage)
            return 0
        }
        if arguments.contains("--capabilities") {
            writeOutput(CapabilityText.table() + "\n")
            return 0
        }
        let options: CLIOptions
        do {
            options = try CLIOptions.parse(arguments)
        } catch {
            writeError("Fehler: \(error.localizedDescription)\n")
            writeOutput(usage)
            return 2
        }

        if options.listSeries { return listSeries(options) }
        if options.checkSeries != nil { return await runCheck(options) }

        writeOutput("Suchlauf startet\n")
        writeSettings(options)
        var storedSearch: StoredSearch?
        if options.usesStore {
            do {
                let url = try StoreLocation.resolve(path: options.storePath)
                let stored = try StoredSearch(url: url, configuration: options.configuration)
                writeOutput("Ablage: \(url.path) | Reihe: \(options.configuration.contract.series)\n")
                writeOutput("Abdeckung: \(stored.coverage.ranges.count.formatted(.number)) Bereiche"
                    + " | fehlend: \(stored.missing.isEmpty ? "nichts" : stored.missing.map { "\($0.lowerBound.formatted(.number))...\($0.upperBound.formatted(.number))" }.joined(separator: ", "))\n")
                guard stored.remaining != nil else {
                    writeOutput("Ablage vollständig; nichts zu rechnen.\n")
                    return 0
                }
                storedSearch = stored
            } catch {
                writeError("Fehler: \(error.localizedDescription)\n")
                return 2
            }
        }
        writeOutput("\n")

        let progress = CLIProgress(options: options)
        let previousHandler = signal(SIGINT, SIG_IGN)
        let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .global())
        let search = Task {
            // Mit Ablage nur die fehlenden Bereiche; der Fortschritt zählt dann genau diese.
            let configuration = storedSearch?.remaining ?? options.configuration
            let phaseProgress = options.profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
            if let phaseProgress { await progress.setProgress(phaseProgress) }
            let addOns = options.profile.coreAddOns(progress: phaseProgress)
            if let stored = storedSearch {
                let run = try await stored.run(profileName: options.profile.name, addOns: addOns) { batch in
                    await progress.accept(batch)
                }
                let series = stored.configuration.contract.series
                let total = try stored.store.bricks(series: series).count
                let ranges = try stored.store.ranges(series: series).count
                writeOutput("Ablage: \(total.formatted(.number)) primitive Ziegel in \(ranges.formatted(.number)) Bereichen der Reihe\n")
                if let run { writeRunDetails(run, store: stored.store) }
                return
            }
            for try await batch in EulerCore.batches(configuration, addOns: addOns) {
                try Task.checkCancellation()
                await progress.accept(batch)
            }
            try Task.checkCancellation()
        }
        interrupt.setEventHandler { search.cancel() }
        interrupt.resume()
        let timer = Task {
            guard options.profile.collectsProgress else { return }
            while !Task.isCancelled {
                await progress.status()
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
            }
        }
        defer {
            timer.cancel()
            interrupt.cancel()
            signal(SIGINT, previousHandler)
        }

        do {
            try await search.value
            timer.cancel()
            await timer.value
            if options.profile.collectsProgress { await progress.status() }
            await progress.finish(incomplete: false)
            return 0
        } catch is CancellationError {
            timer.cancel()
            await timer.value
            if options.profile.collectsProgress { await progress.status() }
            await progress.finish(incomplete: true)
            return 130
        } catch {
            timer.cancel()
            await timer.value
            if options.profile.collectsProgress { await progress.status() }
            await progress.finish(incomplete: true, reason: "Fehler")
            writeError("Fehler: \(error.localizedDescription)\n")
            return 2
        }
    }
}
