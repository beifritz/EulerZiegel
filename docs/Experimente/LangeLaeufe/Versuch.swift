import Foundation
import EulerZiegelCore

@main @MainActor
enum Versuch {
    static var deliveries: [ContinuousClock.Instant] = []
    static func delivery() { deliveries.append(.now) }

    /// Separate Bedienprobe. Die reguläre Messreihe hat keinen zusätzlichen Timer.
    static var delays: [Double] = []
    static func heartbeat() async {
        while !Task.isCancelled {
            let deadline = ContinuousClock.now + .milliseconds(10)
            do {
                try await Task.sleep(until: deadline, tolerance: .zero, clock: .continuous)
            } catch {
                return
            }
            delays.append(deadline.duration(to: .now).inSeconds)
        }
    }

    static func cpu() -> Double {
        var usage = rusage()
        precondition(getrusage(RUSAGE_SELF, &usage) == 0)
        return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
            + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1e6
    }

    static func main() {
        Task(priority: .userInitiated) {
            do {
                try await measure()
                exit(0)
            } catch {
                print(error)
                exit(1)
            }
        }
        RunLoop.main.run()
    }

    static func measure() async throws {
        let args = CommandLine.arguments
        guard let workers = Int(args[2]), let end = Int(args[4]) else { exit(2) }
        let check = args[3] == "check"
        let cancel = args[5] == "stop"
        let folder = URL(fileURLWithPath: args[6])
        let url = folder.appendingPathComponent("run.sqlite")
        let reference = folder.appendingPathComponent("ref.sqlite")
        let config = try EulerCore.Configuration(from: 1, to: end, algorithm: .euclid, mode: .sidePairs)
        if args[3] == "seed" {
            try await StoredSearch(url: reference, configuration: config).run(profileName: "M5", addOns: .init()) { @Sendable _ in }
            return
        }
        if check { try FileManager.default.copyItem(at: reference, to: url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        guard let db = storage.store else { exit(3) }
        let profile = RunProfile(ranges: [.init(start: 1, end: end)], algorithm: .bruteForce,
                                 mode: .direct, workers: workers, rangeSize: 1_000)
        let scan = ScanViewModel()
        scan.profile = profile
        let test = CheckViewModel(profile: profile)
        test.automaticTuning = false
        test.profile = profile
        if check {
            guard let series = try db.series().first else { exit(4) }
            test.prepare(series: series, storage: storage)
            await test.preparation?.value
            precondition(test.plan?.configuration?.workers == workers && test.plan?.configuration?.rangeSize == 1_000)
        }
        let timer = args[5] == "pulse" ? Task { await heartbeat() } : nil
        let start = ContinuousClock.now
        let initial = cpu()
        if check { test.run(storage: storage) } else { scan.scan(store: storage) }
        guard let task = check ? test.task : scan.scanTask else { exit(5) }
        var stop: ContinuousClock.Instant?
        if cancel {
            try await Task.sleep(for: .milliseconds(50))
            stop = .now
            if check { test.stop() } else { scan.stop() }
        }
        await task.value
        timer?.cancel()
        let used = cpu() - initial
        let finish = ContinuousClock.now
        let elapsed = start.duration(to: finish).inSeconds
        let runs = try db.runs()
        let expectedStatus: SearchRunStatus = cancel ? .cancelled : .finished
        // ScanViewModel prüft den Stop bereits vor dem Anlegen des Laufs.
        let earlyStop = cancel && !check && task.isCancelled && runs.isEmpty
            && deliveries.isEmpty && !scan.isScanning && scan.errorMessage == nil
            && !Probe.samples.contains("executor=")
        guard earlyStop || runs.filter({ $0.status == expectedStatus }).count == (check && !cancel ? 2 : 1) else {
            print("Unerwarteter Laufstatus", runs.map { $0.status.rawValue }, deliveries.count, Probe.samples)
            exit(6)
        }
        if !cancel {
            if check {
                precondition(test.matchedCount == (end + 999) / 1000 && test.mismatches.isEmpty)
            } else {
                let plan = try StoredSearch(store: db, configuration: profile.configuration())
                let expected = try SQLiteStore(url: reference).bricks(series: config.contract.series)
                let actual = try db.bricks(series: plan.configuration.contract.series)
                precondition(plan.remaining == nil && actual == expected && !actual.isEmpty)
            }
        }
        if timer != nil {
            print(delays.map { String($0) }.joined(separator: " "))
            return
        }
        let gaps = zip([start] + deliveries, deliveries).map { $0.duration(to: $1).inSeconds }
        print(elapsed, used, used / elapsed, gaps.count, gaps.max() ?? 0,
              stop?.duration(to: finish).inSeconds ?? 0, earlyStop ? "earlyStop " + Probe.samples : Probe.samples, ProcessInfo.processInfo.activeProcessorCount)
    }
}
