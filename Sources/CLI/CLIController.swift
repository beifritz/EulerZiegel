import Darwin
import Dispatch
import EulerZiegelCore
import Foundation

/// Sammelt Teilresultate und schreibt die laufende Terminalausgabe.
private actor CLIProgress {
    private let options: CLIOptions
    private let started = ContinuousClock.now
    private var bricks: [Brick] = []
    private var tripletCount = 0
    private var filterStatistics: BrickSearchFilterStatistics?
    private var phaseProgress: BrickSearchProgress?

    init(options: CLIOptions) {
        self.options = options
    }

    func setProgress(_ progress: BrickSearchProgress) {
        phaseProgress = progress
    }

    func accept(_ batch: BrickSearchBatch) {
        tripletCount += batch.tripletCount ?? 0
        if let statistics = batch.filterStatistics {
            filterStatistics = (filterStatistics ?? BrickSearchFilterStatistics()) + statistics
        }
        bricks.append(contentsOf: batch.bricks)
    }

    func status() {
        let phase = phaseProgress?.snapshot()
        let seconds = phase?.elapsed.components.seconds ?? started.duration(to: .now).components.seconds
        var counts = "Ziegel: \(bricks.count.formatted(.number)) | Laufzeit: \(seconds) s"
        if let filterStatistics {
            counts += " | Filter: Kandidaten \(filterStatistics.candidates.formatted(.number)) | Treffer \(filterStatistics.hits.formatted(.number))"
        }
        var line: String
        if let phase {
            let preparation = options.profile.search.algorithm == .euclid
                ? (options.profile.search.mode == .sidePairs ? "Primitive Seitenpaare erzeugen" : "Tripelgraph erzeugen")
                : "Suche vorbereiten"
            let areas = "Bereiche: \(phase.completedRanges)/\(phase.totalRanges)"
            if phase.isPreparing {
                line = "Vorbereitung (\(preparation)): \(timeText(phase.preparationDuration, total: phase.elapsed)) | \(areas) | \(counts)"
            } else if let duration = phase.searchDuration {
                let fraction = phase.searchFraction.formatted(.percent.precision(.fractionLength(0)))
                let label: String = switch (options.profile.search.mode, options.profile.search.algorithm) {
                case (.sidePairs, .euclid): "Skalieren und Suchen"
                case (.sidePairs, .bruteForce): "Seitenpaare und Suche"
                case (.sidePairs, .gaussian): "Zerlegen und Suchen"
                default: "Suche"
                }
                line = "\(label): \(fraction) | \(timeText(duration, total: phase.elapsed)) | \(areas) | \(counts)"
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
        if options.profile.addOns.enabled && options.profile.addOns.path.tripletCount && options.configuration.capabilities.addOns.contains(.tripletCount) {
            writeOutput("Tripel: \(tripletCount.formatted(.number))\n")
        }
        if let filterStatistics {
            writeOutput("Filter: \(FilterStatisticsText.summary(filterStatistics))\n")
        } else if let hint = FilterStatisticsText.unavailableHint(for: options.profile) {
            writeOutput("Filter: \(hint)\n")
        }
        writeOutput("Euler-Bricks: \(sorted.count.formatted(.number))\n")
        writeOutput("Dauer: \(duration)\n")
        for brick in options.showAll ? sorted[...] : sorted.prefix(3) {
            writeOutput("  Brick(a: \(brick.a.formatted(.number)), b: \(brick.b.formatted(.number)), c: \(brick.c.formatted(.number)))\n")
        }
    }
}

private func timeText(_ duration: Duration, total: Duration) -> String {
    func seconds(_ value: Duration) -> Double {
        let parts = value.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
    let value = seconds(duration)
    let overall = seconds(total)
    let fraction = overall > 0 ? value / overall : 0
    return "\(value.formatted(.number.precision(.fractionLength(1)))) s (\(fraction.formatted(.percent.precision(.fractionLength(0)))))"
}

/// Gibt die Einstellungen vor und nach der Suche gegliedert nach Suchweg, Lauf und Add-ons aus.
private func writeSettings(_ options: CLIOptions) {
    let profile = options.profile
    func onOff(_ value: Bool) -> String { value ? "an" : "aus" }
    writeOutput("Profil: \(profile.name)\n")
    writeOutput("Suchweg: \(CapabilityText.pathName(profile.search.algorithm, profile.search.mode)) | Filter: \(profile.search.filters.rawValue)\n")
    writeOutput("Lauf: \(options.start.formatted(.number))...\(options.end.formatted(.number)) | Worker: \(profile.run.workers.formatted(.number)) | Bereichsgröße: \(profile.run.rangeSize.formatted(.number))\n")
    writeOutput("Add-ons: \(onOff(profile.addOns.enabled))"
        + " | allgemein: Abbruch \(onOff(profile.addOns.general.cancellation)), Fortschritt \(onOff(profile.addOns.general.progress)), Signposts \(onOff(profile.addOns.general.signposts))"
        + " | Suchweg: Tripelzahl \(onOff(profile.addOns.path.tripletCount)), Seitenpaar-Reservierung \(profile.addOns.path.sidePairCapacity), Filterstatistik \(onOff(profile.addOns.path.filterStatistics))\n")
    if let hint = CapabilityText.ineffectiveHint(profile) {
        writeOutput("Hinweis: \(hint)\n")
    }
}

/// Gruppierte Kurzhilfe der Argumente.
private let usage = """
    Verwendung: eulerziegel [Optionen] | --profile <Datei.json> [Ausgabe- und Add-on-Optionen]
      Suchweg:              --algo euclid|brute-force|gaussian  --mode direct|side-pairs
                            --filters none|parity|residues|parity,residues
      Lauf:                 --start <Int>  --end <Int>  --workers <Int>  --range-size <Int>
      Add-ons allgemein:    --add-ons on|off  --cancellation on|off  --progress on|off  --signposts on|off
      Add-ons des Suchwegs: --triplet-count on|off  --side-pair-capacity <Int>  --filter-stats on|off
      Ausgabe:              --all  --help  --capabilities (Fähigkeiten je Suchweg)

    """

private func writeOutput(_ message: String) {
    FileHandle.standardOutput.write(Data(message.utf8))
}

private func writeError(_ message: String) {
    FileHandle.standardError.write(Data(message.utf8))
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

        writeOutput("Suchlauf startet\n")
        writeSettings(options)
        writeOutput("\n")

        let progress = CLIProgress(options: options)
        let previousHandler = signal(SIGINT, SIG_IGN)
        let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .global())
        let search = Task {
            let configuration = options.configuration
            let phaseProgress = options.profile.collectsProgress ? BrickSearchProgress(configuration: configuration) : nil
            if let phaseProgress { await progress.setProgress(phaseProgress) }
            let addOns = options.profile.coreAddOns(progress: phaseProgress)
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
