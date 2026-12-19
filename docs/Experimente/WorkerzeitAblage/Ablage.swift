import Foundation
import EulerZiegelCore
import SQLite3
import Synchronization

/// Prüft den zeitgesteuerten Schreibpuffer der Versuchsfassung von StoredSearch.
enum Ablage {
    static func test(_ folder: URL) async throws {
        setlinebuf(stdout)
        for mode in [EulerCore.Mode.direct, .sidePairs] {
            try await deadline(folder, mode)
            try await pauseAndStop(folder, mode)
            try await fullBuffer(folder, mode)
            try await writeFailure(folder, mode)
            try await processKill(folder, mode)
        }
    }

    // MARK: Hilfen

    static func set(_ values: [String: String?]) {
        for (key, value) in values {
            if let value { setenv(key, value, 1) } else { unsetenv(key) }
        }
    }

    static func reset() {
        Measurement.received.withLock { $0 = 0 }
        Measurement.maxPending.withLock { $0 = 0 }
        Measurement.deliveries.withLock { $0.removeAll() }
    }

    static func covered(_ url: URL, _ config: EulerCore.Configuration) throws -> [ClosedRange<Edge>] {
        try StoredSearch(url: url, configuration: config).coverage.ranges
    }

    static func rangeCount(_ url: URL) -> Int {
        var connection: OpaquePointer?
        var statement: OpaquePointer?
        precondition(sqlite3_open(url.path, &connection) == SQLITE_OK)
        defer { sqlite3_close(connection) }
        precondition(sqlite3_prepare_v2(connection, "SELECT COUNT(*) FROM ranges", -1, &statement, nil) == SQLITE_OK)
        defer { sqlite3_finalize(statement) }
        precondition(sqlite3_step(statement) == SQLITE_ROW)
        return Int(sqlite3_column_int64(statement, 0))
    }

    static func edges(_ ranges: [ClosedRange<Edge>]) -> Int { ranges.reduce(0) { $0 + $1.count } }

    /// Ergänzt die Lücken mit dem normalen Ablauf und vergleicht mit der Suche ohne Ablage.
    static func complete(_ url: URL, _ config: EulerCore.Configuration) async throws {
        set(["STORE_MS": nil])
        let rest = try StoredSearch(url: url, configuration: config)
        try await rest.run(profileName: "Rest", addOns: .init()) { _ in }
        let done = try StoredSearch(url: url, configuration: config)
        let stored = try done.store.bricks(series: config.contract.series)
        let expected = try await Versuch.reference(config)
        precondition(done.remaining == nil && stored.sorted() == expected.sorted(), "Bestand weicht ab")
    }

    // MARK: Fälle

    /// Nach der ersten Lieferung folgt lange keine weitere. Die Frist muss trotzdem greifen.
    static func deadline(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        reset()
        set(["STORE_MS": "200", "TICK_MS": nil])
        let url = folder.appendingPathComponent("frist-\(mode.rawValue).sqlite")
        let config = try EulerCore.Configuration(from: 1, to: 1_000_000_001, algorithm: .bruteForce, mode: mode,
            workers: 1, rangeSize: 1_000, selection: [1...300, 1_000_000_001...1_000_000_001])
        let search = try StoredSearch(url: url, configuration: config)
        let first = Mutex<ContinuousClock.Instant?>(nil)
        let task = Task { () throws -> Void in
            try await search.run(profileName: "Frist", addOns: .init(enabled: true, cancellation: true)) { _ in
                first.withLock { value in if value == nil { value = ContinuousClock.now } }
            }
        }
        while first.withLock({ $0 }) == nil { try await Task.sleep(for: .milliseconds(2)) }
        try await Task.sleep(for: .milliseconds(50))
        let early = try covered(url, config)
        try await Task.sleep(for: .milliseconds(350))
        let late = try covered(url, config)
        let running = try search.store.runs().first?.status == .running
        task.cancel()
        _ = try? await task.value
        precondition(running, "Lauf endete vor der Prüfung")
        precondition(early.isEmpty && late == [1...300], "Frist nicht eingehalten: \(early) \(late)")
        let cancelled = try search.store.runs().first?.status
        precondition(cancelled == .cancelled)
        print(mode, "Frist ohne Folgelieferung OK")
    }

    /// Pause schreibt den Rest. Benachbarte Teile werden vereinigt. Stop sichert alles Empfangene.
    static func pauseAndStop(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        reset()
        set(["STORE_MS": "60000", "TICK_MS": "20"])
        let url = folder.appendingPathComponent("pause-\(mode.rawValue).sqlite")
        let config = try EulerCore.Configuration(from: 1, to: 200_000, algorithm: .bruteForce, mode: mode,
                                                 workers: 4, rangeSize: 50_000)
        let search = try StoredSearch(url: url, configuration: config)
        let control = EulerCore.RunControl()
        let task = Task { () throws -> Void in
            try await search.run(profileName: "Pause", addOns: .init(enabled: true, cancellation: true),
                                 control: control) { _ in }
        }
        try await Task.sleep(for: .milliseconds(300))
        let before = try covered(url, config)
        precondition(before.isEmpty, "Vor Pause geschrieben")
        control.pause()
        while control.state != .paused { try await Task.sleep(for: .milliseconds(1)) }
        try await Task.sleep(for: .milliseconds(100))
        let paused = try covered(url, config)
        let received = Measurement.received.withLock { $0 }
        let parts = Measurement.deliveries.withLock { $0.count }
        let ranges = rangeCount(url)
        precondition(edges(paused) == received && ranges <= 4 && parts > ranges,
                     "Pause: \(edges(paused)) von \(received) Kanten, \(ranges) Bereiche aus \(parts) Teilen")
        control.resume()
        try await Task.sleep(for: .milliseconds(300))
        task.cancel()
        _ = try? await task.value
        let stopped = try covered(url, config)
        let total = Measurement.received.withLock { $0 }
        precondition(edges(stopped) == total && total > received, "Stop: \(edges(stopped)) von \(total)")
        let cancelled = try search.store.runs().first?.status
        precondition(cancelled == .cancelled)
        print(mode, "Pause:", parts, "Teile in", ranges, "Bereichen; Stop:", rangeCount(url), "Bereiche,",
              total, "Kanten gesichert")
        try await complete(url, config)
    }

    /// Bei vollem Puffer schreibt der Lieferant selbst und wartet so auf SQLite.
    static func fullBuffer(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        reset()
        set(["STORE_MS": "60000", "STORE_MAX": "8", "TICK_MS": "20"])
        defer { set(["STORE_MAX": nil]) }
        let url = folder.appendingPathComponent("voll-\(mode.rawValue).sqlite")
        let config = try EulerCore.Configuration(from: 1, to: 100_000, algorithm: .bruteForce, mode: mode,
                                                 workers: 4, rangeSize: 25_000)
        let search = try StoredSearch(url: url, configuration: config)
        try await search.run(profileName: "Voll", addOns: .init()) { _ in }
        let most = Measurement.maxPending.withLock { $0 }
        let parts = Measurement.deliveries.withLock { $0.count }
        precondition(most <= 8 && parts > 8, "Puffer: höchstens \(most) aus \(parts) Teilen")
        print(mode, "Voller Puffer: höchstens", most, "Teile,", parts, "Teile in", rangeCount(url), "Bereichen")
        try await complete(url, config)
    }

    /// Ein Trigger verwirft jeden Bereich außer dem ersten. Nur Geschriebenes bleibt bestätigt.
    static func writeFailure(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        reset()
        set(["STORE_MS": "100", "TICK_MS": "20"])
        let url = folder.appendingPathComponent("fehler-\(mode.rawValue).sqlite")
        let config = try EulerCore.Configuration(from: 1, to: 50_000, algorithm: .bruteForce, mode: mode,
                                                 workers: 1, rangeSize: 50_000)
        let search = try StoredSearch(url: url, configuration: config)
        var connection: OpaquePointer?
        precondition(sqlite3_open(url.path, &connection) == SQLITE_OK)
        defer { sqlite3_close(connection) }
        precondition(sqlite3_exec(connection, """
            CREATE TRIGGER reject_part BEFORE INSERT ON ranges WHEN NEW.start_edge > 1
            BEGIN SELECT RAISE(ABORT, 'experiment'); END;
            """, nil, nil, nil) == SQLITE_OK)
        do {
            try await search.run(profileName: "Fehler", addOns: .init()) { _ in }
            fatalError("Schreibfehler fehlt")
        } catch { precondition(String(describing: error).contains("experiment")) }
        let kept = try covered(url, config)
        let received = Measurement.received.withLock { $0 }
        precondition(kept.count == 1 && kept[0].lowerBound == 1 && edges(kept) < received)
        let failed = try search.store.runs().first?.status
        precondition(failed == .failed)
        precondition(sqlite3_exec(connection, "DROP TRIGGER reject_part", nil, nil, nil) == SQLITE_OK)
        print(mode, "Schreibfehler: bestätigt", kept[0], "von", received, "empfangenen Kanten")
        try await complete(url, config)
    }

    /// Ein Kindprozess wird mitten im Lauf hart beendet. Ungeschriebene Teile bleiben offen.
    static func processKill(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        let url = folder.appendingPathComponent("absturz-\(mode.rawValue).sqlite")
        let child = Process()
        child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        child.arguments = ["--absturz", mode.rawValue, url.path]
        var environment = ProcessInfo.processInfo.environment
        environment["STORE_MS"] = "150"
        environment["TICK_MS"] = "20"
        child.environment = environment
        let pipe = Pipe()
        child.standardOutput = pipe
        try child.run()
        child.waitUntilExit()
        precondition(child.terminationReason == .uncaughtSignal && child.terminationStatus == SIGKILL)
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        guard let received = Int(output.trimmingCharacters(in: .whitespacesAndNewlines)) else { fatalError(output) }
        let config = try crashConfiguration(mode)
        let kept = try covered(url, config)
        let status = try SQLiteStore(url: url).runs().first?.status
        precondition(status == .running && edges(kept) <= received, "Absturz: \(edges(kept)) > \(received)")
        print(mode, "Prozessabbruch: bestätigt", edges(kept), "von", received, "empfangenen Kanten")
        try await complete(url, config)
    }

    static func crashConfiguration(_ mode: EulerCore.Mode) throws -> EulerCore.Configuration {
        try EulerCore.Configuration(from: 1, to: 100_000, algorithm: .bruteForce, mode: mode,
                                    workers: 4, rangeSize: 25_000)
    }

    /// Kindprozess: rechnet 500 ms, meldet die empfangenen Kanten und beendet sich mit SIGKILL.
    static func crash(_ mode: EulerCore.Mode, _ path: String) async throws {
        let search = try StoredSearch(url: URL(fileURLWithPath: path), configuration: crashConfiguration(mode))
        _ = Task { try await search.run(profileName: "Absturz", addOns: .init()) { _ in } }
        try await Task.sleep(for: .milliseconds(500))
        print(Measurement.received.withLock { $0 })
        fflush(stdout)
        kill(getpid(), SIGKILL)
    }
}
