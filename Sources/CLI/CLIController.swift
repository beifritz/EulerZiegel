import Darwin
import Dispatch
import EulerZiegelCore
import Foundation

/// Sammelt Teilresultate und schreibt die laufende Terminalausgabe.
private actor CLIProgress {
    private let options: CLIOptions
    private let started = ContinuousClock.now
    private var completed = 0
    private var bricks: [Brick] = []
    private var tripletCount = 0
    private var phaseProgress: BrickSearchProgress?

    init(options: CLIOptions) {
        self.options = options
    }

    func setProgress(_ progress: BrickSearchProgress) {
        phaseProgress = progress
    }

    func accept(_ batch: BrickSearchBatch) {
        completed += batch.edges.count
        tripletCount += batch.tripletCount ?? 0
        bricks.append(contentsOf: batch.bricks)
    }

    func status() {
        let progress = completed == 0
            ? "Vorbereitung / erster Bereich läuft"
            : String(format: "%.0f%%", 100 * Double(completed) / Double(options.end - options.start + 1))
        let seconds = started.duration(to: .now).components.seconds
        let phase = phaseProgress?.snapshot()
        var phaseText: String
        if let phase, !phase.isPreparing {
            let scan = phase.scanFraction.formatted(.percent.precision(.fractionLength(0)))
            if options.profile.mode == .sidePairs {
                let pairs = phase.pairsFraction.formatted(.percent.precision(.fractionLength(0)))
                let label = options.profile.algorithm == .euclid ? "Skalieren" : "Seitenpaare"
                phaseText = "\(label): \(pairs) | scanC: \(scan)"
            } else {
                phaseText = "Suche: \(scan)"
            }
            phaseText += " | Bereiche: \(phase.completedRanges)/\(phase.totalRanges)"
        } else {
            phaseText = "Vorbereitung"
        }
        let message = "Fortschritt: \(progress) | \(phaseText) | Ziegel: \(bricks.count.formatted(.number)) | Laufzeit: \(seconds) s"
        writeError("\(message)\n")
    }

    func finish(incomplete: Bool, reason: String = "abgebrochen") {
        let duration = started.duration(to: .now)
        let sorted = bricks.sorted()
        writeOutput(incomplete ? "\nErgebnis unvollständig (\(reason))\n" : "\nErgebnis vollständig\n")
        writeSettings(options)
        if options.profile.algorithm != .bruteForce || options.profile.mode != .direct {
            writeOutput("Tripel: \(tripletCount.formatted(.number))\n")
        }
        writeOutput("Euler-Bricks: \(sorted.count.formatted(.number))\n")
        writeOutput("Dauer: \(duration)\n")
        for brick in options.showAll ? sorted[...] : sorted.prefix(3) {
            writeOutput("  Brick(a: \(brick.a.formatted(.number)), b: \(brick.b.formatted(.number)), c: \(brick.c.formatted(.number)))\n")
        }
    }
}

/// Gibt die Einstellungen vor und nach der Suche einheitlich aus.
private func writeSettings(_ options: CLIOptions) {
    writeOutput("Profil: \(options.profile.name)\n")
    writeOutput("Bereich: \(options.start.formatted(.number))...\(options.end.formatted(.number))\n")
    writeOutput("Strategie: \(options.strategyName)\n")
    writeOutput("Worker: \(options.profile.workers.formatted(.number))\n")
    writeOutput("Bereichsgröße: \(options.profile.rangeSize.formatted(.number))\n")
}

private func writeOutput(_ message: String) {
    FileHandle.standardOutput.write(Data(message.utf8))
}

private func writeError(_ message: String) {
    FileHandle.standardError.write(Data(message.utf8))
}

/// Führt einen CLI-Lauf mit Live-Ausgabe und kooperativem Abbruch aus.
struct CLIController {
    static func run() async -> Int {
        let options: CLIOptions
        do {
            options = try CLIOptions.parse(Array(CommandLine.arguments.dropFirst()))
        } catch {
            writeError("Fehler: \(error.localizedDescription)\n")
            writeOutput(
                "Verwendung: eulerziegel [--start <Int>] [--end <Int>] "
                    + "[--algo euclid|brute-force] [--mode direct|side-pairs] [--all]\n"
                    + "[--filters none|parity|residues|parity,residues]\n"
                    + "[--workers <Int>] [--range-size <Int>]\n"
                    + "oder: eulerziegel --profile <Datei.json> [--all]\n"
            )
            return 2
        }

        writeOutput("Suchlauf startet\n")
        writeSettings(options)
        writeOutput("\n")

        let progress = CLIProgress(options: options)
        let previousHandler = signal(SIGINT, SIG_IGN)
        let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .global())
        let search = Task {
            let configuration = try options.profile.configuration()
            let phaseProgress = BrickSearchProgress(configuration: configuration)
            await progress.setProgress(phaseProgress)
            for try await batch in EulerCore.batches(configuration, progress: phaseProgress) {
                try Task.checkCancellation()
                await progress.accept(batch)
            }
            try Task.checkCancellation()
        }
        interrupt.setEventHandler { search.cancel() }
        interrupt.resume()
        let timer = Task {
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
            await progress.status()
            await progress.finish(incomplete: false)
            return 0
        } catch is CancellationError {
            timer.cancel()
            await timer.value
            await progress.finish(incomplete: true)
            return 130
        } catch {
            timer.cancel()
            await timer.value
            await progress.finish(incomplete: true, reason: "Fehler")
            writeError("Fehler: \(error.localizedDescription)\n")
            return 2
        }
    }
}
