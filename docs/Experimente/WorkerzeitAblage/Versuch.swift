import Foundation
import EulerZiegelCore
import SQLite3

@main
@MainActor
enum Versuch {
    static func main() {
        Task {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
                defer { try? FileManager.default.removeItem(at: folder) }
                let args = CommandLine.arguments
                if args.dropFirst().first == "--puffer" {
                    try await Puffer.test(folder)
                } else if args.dropFirst().first == "--ablage" {
                    try await Ablage.test(folder)
                } else if args.count == 4, args[1] == "--absturz", let mode = EulerCore.Mode(rawValue: args[2]) {
                    try await Ablage.crash(mode, args[3])
                } else if args.dropFirst().first == "--lang" {
                    guard args.count == 7, let n = Int(args[2]), let mode = EulerCore.Mode(rawValue: args[3]),
                          let to = Int(args[5]), let size = Int(args[6]) else { exit(2) }
                    try await long(folder, n, mode, args[4] == "db", to, size)
                } else if args.count == 1 {
                    for mode in [EulerCore.Mode.direct, .sidePairs] {
                        try await check(folder, mode)
                        if ProcessInfo.processInfo.environment["TICK_MS"] != nil { try await pause(folder, mode) }
                    }
                } else {
                    guard args.count == 4, let n = Int(args[1]), [4, 10].contains(n),
                          let mode = EulerCore.Mode(rawValue: args[2]) else { exit(2) }
                    try await scan(folder, n, mode, args[3] == "db")
                }
                exit(0)
            } catch {
                print(error)
                exit(1)
            }
        }
        RunLoop.main.run()
    }

    /// Die erste kleine Lieferung ist bestätigt, während die nächste große Kante rechnet.
    static func check(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        Measurement.waits.withLock { $0.removeAll() }
        let url = folder.appendingPathComponent(mode.rawValue + ".sqlite")
        let storage = StoreViewModel()
        try await storage.open(url: url)
        guard let db = storage.store else { fatalError() }
        let model = ScanViewModel()
        model.profile = RunProfile(ranges: [.init(start: 1, end: 300), .init(start: 500_000_001, end: 500_000_001)],
                                   algorithm: .bruteForce, mode: mode, workers: 1, rangeSize: 1_000)
        let config = try model.profile.configuration()
        model.scan(store: storage)
        while model.isScanning && model.receivedBrickCount == 0 { try await Task.sleep(for: .milliseconds(5)) }
        try await Task.sleep(for: .milliseconds(60))
        precondition(model.isScanning)
        let stop = ContinuousClock.now
        model.stop()
        await model.scanTask?.value
        let stopped = stop.duration(to: .now)
        let records = try db.runs()
        let resume = try StoredSearch(url: url, configuration: config)
        precondition(records.first?.status == .cancelled && resume.missing == [500_000_001...500_000_001])
        let first = try db.bricks(series: config.contract.series)
        precondition(first.sorted() == model.rows.map(\.brick).sorted())
        model.scan(store: storage)
        await model.scanTask?.value
        let complete = try StoredSearch(url: url, configuration: config)
        let stored = try db.bricks(series: config.contract.series)
        try await verify(config, complete.remaining == nil, stored, stopped, folder, mode)
    }

    /// Pause, Fortsetzen und Stop innerhalb eines einzelnen langen Originalpakets.
    /// Die Pause muss nach dem nächsten Takt greifen und darf keine Lieferung mehr zulassen.
    static func pause(_ folder: URL, _ mode: EulerCore.Mode) async throws {
        Measurement.deliveries.withLock { $0.removeAll() }
        func deliveries() -> Int { Measurement.deliveries.withLock { $0.count } }
        let url = folder.appendingPathComponent("pause-" + mode.rawValue + ".sqlite")
        let storage = StoreViewModel()
        try await storage.open(url: url)
        guard let db = storage.store else { fatalError() }
        let model = ScanViewModel()
        let last = 50_000
        model.profile = RunProfile(ranges: [.init(start: 1, end: last)], algorithm: .bruteForce,
                                   mode: mode, workers: 1, rangeSize: last)
        let config = try model.profile.configuration()
        model.scan(store: storage)
        while model.isScanning && deliveries() == 0 { try await Task.sleep(for: .milliseconds(2)) }
        guard let control = model.control else { fatalError("Pausensteuerung fehlt") }
        let requested = ContinuousClock.now
        control.pause()
        while control.state != .paused {
            precondition(model.isScanning, "Paket endete vor der Pause")
            try await Task.sleep(for: .milliseconds(1))
        }
        let confirmed = requested.duration(to: .now)
        let held = deliveries()
        try await Task.sleep(for: .milliseconds(200))
        precondition(deliveries() == held && control.state == .paused && model.isScanning)
        let gap = try StoredSearch(url: url, configuration: config).missing
        precondition(gap.count == 1 && gap[0].lowerBound > 1 && gap[0].upperBound == last)
        control.resume()
        while deliveries() == held { try await Task.sleep(for: .milliseconds(2)) }
        model.stop()
        await model.scanTask?.value
        let stopped = try StoredSearch(url: url, configuration: config).missing
        let status = try db.runs().first?.status
        precondition(status == .cancelled && stopped.count == 1
                     && stopped[0].lowerBound > gap[0].lowerBound && stopped[0].upperBound == last)
        model.scan(store: storage)
        await model.scanTask?.value
        let complete = try StoredSearch(url: url, configuration: config)
        let expected = try await reference(config)
        let stored = try db.bricks(series: config.contract.series)
        precondition(complete.remaining == nil && stored.sorted() == expected.sorted())
        print(mode, "Pause bestätigt nach", confirmed, "bei Kante", gap[0].lowerBound - 1, "von", last, "Treffer", expected.count)
    }

    /// Treffer der normalen Suche mit festen Paketen.
    nonisolated static func reference(_ config: EulerCore.Configuration) async throws -> [Brick] {
        var expected: [Brick] = []
        try await EulerCore.fixedBatches(config, addOns: .init()) { expected += $0.bricks }
        return expected
    }

    nonisolated static func verify(_ config: EulerCore.Configuration, _ complete: Bool, _ stored: [Brick],
                                   _ stopped: Duration, _ folder: URL, _ mode: EulerCore.Mode) async throws {
        var expected: [Brick] = []
        try await EulerCore.fixedBatches(config, addOns: .init()) { expected += $0.bricks }
        precondition(complete && expected.sorted() == stored.sorted())
        print(mode, "Stop und Wiederaufnahme", stopped, "Treffer", stored.count)

        let other = folder.appendingPathComponent("write-" + mode.rawValue + ".sqlite")
        let failure = try StoredSearch(url: other, configuration: .init(from: 1, to: 10_000,
            algorithm: .bruteForce, mode: mode, workers: 1, rangeSize: 5_000))
        var connection: OpaquePointer?
        precondition(sqlite3_open(other.path, &connection) == SQLITE_OK)
        defer { sqlite3_close(connection) }
        let trigger = """
        CREATE TRIGGER reject_part BEFORE INSERT ON ranges WHEN NEW.start_edge > 1
        BEGIN SELECT RAISE(ABORT, 'experiment'); END;
        """
        precondition(sqlite3_exec(connection, trigger, nil, nil, nil) == SQLITE_OK)
        var accepted: [ClosedRange<Int>] = []
        do {
            try await failure.run(profileName: "Fehler", addOns: .init()) { accepted.append($0.edges) }
            fatalError("Schreibfehler fehlt")
        } catch { precondition(String(describing: error).contains("experiment")) }
        let failed = try failure.store.runs()
        let reopened = try StoredSearch(url: other, configuration: failure.configuration)
        precondition(failed.first?.status == .failed && accepted.count == 1 && accepted == reopened.coverage.ranges)
        precondition(sqlite3_exec(connection, "DROP TRIGGER reject_part", nil, nil, nil) == SQLITE_OK)
        try await reopened.run(profileName: "Rest", addOns: .init()) { _ in }
        let restored = try StoredSearch(url: other, configuration: failure.configuration)
        precondition(restored.remaining == nil)

        let seed = try StoredSearch(url: folder.appendingPathComponent("check-" + mode.rawValue + ".sqlite"),
            configuration: .init(from: 1, to: 30_000, algorithm: .gaussian, workers: 1, rangeSize: 30_000))
        try await seed.run(profileName: "Bestand", addOns: .init()) { _ in }
        let checker = try EulerCore.Configuration(from: 1, to: 30_000, algorithm: .bruteForce,
                                                  mode: mode, workers: 4, rangeSize: 10_000)
        let series = seed.configuration.contract.series
        let plan = try StoredCheck(store: seed.store, reference: series, checker: checker)
        let cancelled = Task {
            try await plan.run(profileName: "Teilprüfung", addOns: .init(enabled: true, cancellation: true),
                               onBatch: { _ in withUnsafeCurrentTask { $0?.cancel() } }) { _ in fatalError() }
        }
        do { _ = try await cancelled.value; fatalError() } catch is CancellationError {}
        let again = try StoredCheck(store: seed.store, reference: series, checker: checker)
        precondition(again.ranges == [1...30_000])
        var edges = 0
        var checks = 0
        try await again.run(profileName: "Langsam", addOns: .init(), onBatch: { part in
            edges += part.edges.count
            try? await Task.sleep(for: .milliseconds(25))
        }) { check in
            precondition(check.isMatch && edges == 30_000)
            checks += 1
        }
        let final = try StoredCheck(store: seed.store, reference: series, checker: checker)
        precondition(checks == 1 && final.ranges.isEmpty)
        let wait = Measurement.waits.withLock { $0.max() ?? .zero }
        print(mode, "Schreibfehler, Teilprüfung und langsamer Empfänger OK, maximale Wartezeit", wait)
    }

    /// Langer Lauf für den Taktvergleich. Misst Scan, Bestandsbereiche, Laden und eine Gauß-Prüfung.
    /// Ausgabe: Dauer_s ersteZeile_s Lieferungen Bereiche Laden_ms Prüfen_s, danach die Trefferliste.
    static func long(_ folder: URL, _ workers: Int, _ mode: EulerCore.Mode, _ store: Bool,
                     _ to: Int, _ size: Int) async throws {
        let storage = StoreViewModel()
        let model = ScanViewModel()
        let url = folder.appendingPathComponent("lang.sqlite")
        if store { try await storage.open(url: url) }
        model.profile = RunProfile(ranges: [.init(start: 1, end: to)], algorithm: .bruteForce,
                                   mode: mode, workers: workers, rangeSize: size)
        let config = try model.profile.configuration()
        let start = ContinuousClock.now
        if store { model.scan(store: storage) } else { model.scan() }
        var first: Duration?
        while model.isScanning && first == nil {
            if !model.rows.isEmpty { first = start.duration(to: .now) }
            try await Task.sleep(for: .milliseconds(5))
        }
        await model.scanTask?.value
        let elapsed = start.duration(to: .now)
        guard model.errorMessage == nil else { fatalError(model.errorMessage ?? "") }
        let rows = model.rows.map(\.brick).sorted()
        let deliveries = Measurement.deliveries.withLock { $0.count }
        var ranges = 0, load = Duration.zero, check = Duration.zero
        if let db = storage.store {
            var connection: OpaquePointer?
            var statement: OpaquePointer?
            precondition(sqlite3_open(url.path, &connection) == SQLITE_OK)
            precondition(sqlite3_prepare_v2(connection, "SELECT COUNT(*) FROM ranges", -1, &statement, nil) == SQLITE_OK)
            precondition(sqlite3_step(statement) == SQLITE_ROW)
            ranges = Int(sqlite3_column_int64(statement, 0))
            sqlite3_finalize(statement)
            sqlite3_close(connection)
            let loading = ContinuousClock.now
            let request = try StoredSearch(url: url, configuration: config)
            load = loading.duration(to: .now)
            let found = try db.bricks(series: config.contract.series)
            precondition(request.remaining == nil && found.sorted() == rows)
            check = try await gaussCheck(url, config.contract.series, to, workers, size)
        }
        print(elapsed.inSeconds, (first ?? elapsed).inSeconds, deliveries, ranges,
              load.inSeconds * 1000, check.inSeconds)
        print(rows.map { "\($0.a)/\($0.b)/\($0.c)" }.joined(separator: ","))
    }

    /// Prüft alle abgelegten Bereiche mit Gauß über eine eigene Verbindung und misst die Dauer.
    nonisolated static func gaussCheck(_ url: URL, _ series: String, _ to: Int, _ workers: Int,
                                       _ size: Int) async throws -> Duration {
        let checker = try EulerCore.Configuration(from: 1, to: to, algorithm: .gaussian,
                                                  workers: workers, rangeSize: size)
        let checking = ContinuousClock.now
        let plan = try StoredCheck(store: SQLiteStore(url: url), reference: series, checker: checker)
        var matches = 0
        try await plan.run(profileName: "Prüfung", addOns: .init()) { result in
            precondition(result.isMatch)
            matches += 1
        }
        precondition(matches > 0)
        return checking.duration(to: .now)
    }

    static func scan(_ folder: URL, _ workers: Int, _ mode: EulerCore.Mode, _ store: Bool) async throws {
        let storage = StoreViewModel()
        let model = ScanViewModel()
        let url = folder.appendingPathComponent("bench.sqlite")
        if store { try await storage.open(url: url) }
        model.profile = RunProfile(ranges: [.init(start: 1, end: 100_037)], algorithm: .bruteForce,
                                   mode: mode, workers: workers, rangeSize: 5_000)
        let start = ContinuousClock.now
        if store { model.scan(store: storage) } else { model.scan() }
        var first: Duration?
        while model.isScanning && first == nil {
            if !model.rows.isEmpty { first = start.duration(to: .now) }
            try await Task.sleep(for: .milliseconds(5))
        }
        await model.scanTask?.value
        let elapsed = start.duration(to: .now)
        guard let snapshot = model.phaseProgress, model.errorMessage == nil else { fatalError(model.errorMessage ?? "Fortschritt fehlt") }
        precondition(snapshot.totalRanges == 21 && snapshot.completedRanges == 21 && snapshot.completedEdges == 100_037)
        let rows = model.rows.map(\.brick).sorted()
        if let db = storage.store {
            let request = try StoredSearch(store: db, configuration: model.profile.configuration())
            let found = try db.bricks(series: request.configuration.contract.series)
            precondition(request.remaining == nil && found.sorted() == rows)
        }
        let deliveries = Measurement.deliveries.withLock { $0.count }
        let wait = Measurement.waits.withLock { $0.max() ?? .zero }
        var usage = rusage()
        precondition(getrusage(RUSAGE_SELF, &usage) == 0)
        let mb = Double(usage.ru_maxrss) / 1_048_576
        print(mode.rawValue, workers, store, elapsed.inSeconds, (first ?? elapsed).inSeconds,
              deliveries == 0 ? snapshot.completedRanges : deliveries, wait.inSeconds, mb)
        print(rows.map { "\($0.a)/\($0.b)/\($0.c)" }.joined(separator: ","))
    }
}
