import Foundation
import SQLite3
import Synchronization
import Testing
@testable import EulerZiegelCore

/// Führt SQL direkt aus, z. B. um einen widersprüchlichen Bestand wie nach einer Handbearbeitung herzustellen.
func manipulate(_ url: URL, _ sql: String) throws {
    var db: OpaquePointer?
    guard sqlite3_open(url.path, &db) == SQLITE_OK else { throw StoreError.inconsistent("öffnen") }
    defer { sqlite3_close(db) }
    // Wie `SQLiteStore`: kurz auf Sperren anderer Verbindungen warten statt sofort zu scheitern.
    sqlite3_busy_timeout(db, 5_000)
    guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
        throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
    }
}

/// Liest eine einzelne Ganzzahl direkt aus der Datei, z. B. eine Anzahl oder die Schemaversion.
func storedInt(_ url: URL, _ sql: String) throws -> Int {
    var db: OpaquePointer?
    guard sqlite3_open(url.path, &db) == SQLITE_OK else { throw StoreError.inconsistent("öffnen") }
    defer { sqlite3_close(db) }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, sqlite3_step(statement) == SQLITE_ROW else {
        throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
    }
    defer { sqlite3_finalize(statement) }
    return Int(sqlite3_column_int64(statement, 0))
}

/// Alle verschiedenen Ziegel der Tabelle `bricks`, aufsteigend.
func storedBricks(_ url: URL) throws -> [Brick] {
    var db: OpaquePointer?
    guard sqlite3_open(url.path, &db) == SQLITE_OK else { throw StoreError.inconsistent("öffnen") }
    defer { sqlite3_close(db) }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, "SELECT a, b, c FROM bricks ORDER BY a, b, c", -1, &statement, nil) == SQLITE_OK else {
        throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
    }
    defer { sqlite3_finalize(statement) }
    var bricks: [Brick] = []
    while sqlite3_step(statement) == SQLITE_ROW {
        let edges = (0..<3).map { Edge(sqlite3_column_int64(statement, $0)) }
        bricks.append(try #require(Brick(a: edges[0], b: edges[1], c: edges[2])))
    }
    return bricks
}

@Suite("Abdeckung und Fortsetzbarkeit")
struct CoverageTests {
    @Test("Lücken bei leerem, unregelmäßigem und überstehendem Bestand")
    func missing() throws {
        #expect(Coverage().missing(in: 1...100) == [1...100])
        let coverage = try Coverage([301...375, 120...199, 1...43, 501...600])
        #expect(coverage.ranges == [1...43, 120...199, 301...375, 501...600])
        #expect(coverage.missing(in: 44...500) == [44...119, 200...300, 376...500])
        #expect(coverage.missing(in: 1...1_000) == [44...119, 200...300, 376...500, 601...1_000])
        #expect(coverage.missing(in: 130...140).isEmpty)
        #expect(coverage.missing(in: 150...250) == [200...250])
    }

    @Test("Überlappende Bereiche werden abgelehnt, angrenzende angenommen")
    func overlap() throws {
        var coverage = try Coverage([1...100, 101...200])
        #expect(throws: StoreError.overlappingRange(150...250)) { try coverage.insert(150...250) }
        #expect(throws: StoreError.overlappingRange(50...50)) { try coverage.insert(50...50) }
        try coverage.insert(201...300)
        #expect(coverage.missing(in: 1...300).isEmpty)
    }

    @Test("Fortsetzbar bei gleichem Suchweg, Optionen und Untergrenze; Obergrenze darf wachsen")
    func continuation() throws {
        let base = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid).contract
        #expect(try EulerCore.Configuration(from: 1, to: 5_000, algorithm: .euclid).contract.series == base.series)
        #expect(try EulerCore.Configuration(from: 2, to: 1_000, algorithm: .euclid).contract.series != base.series)
        #expect(try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, options: ["generator": "berggren"]).contract.series != base.series)
        #expect(try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, mode: .direct).contract.series != base.series)
        #expect(base.series == "euclid/side-pairs generator=mn ab 1")
    }

    @Test("Fehlende Bereiche werden zur Auswahl")
    func remaining() throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 50)
        let coverage = try Coverage([1...300, 501...700])
        let remaining = try #require(try configuration.remaining(after: coverage))
        #expect(remaining.selection == [301...500, 701...1_000])
        #expect(remaining.contract == configuration.contract)
        #expect(remaining.rangeSize == 50)
        #expect(try configuration.remaining(after: Coverage([1...1_000])) == nil)
    }
}

@Suite("Ergebnisablage in SQLite", .timeLimit(.minutes(1)))
struct StoreSQLiteTests {
    @Test("Zählreihe zählt nur bis zur vollständigen Grenze; Suchwege ab 1 liefern gleiche Werte")
    func countSeries() async throws {
        #expect(SQLiteStore.CountSeries.supportEdges(upTo: 1_000) == [10, 20, 50, 100, 200, 500, 1_000])
        #expect(SQLiteStore.CountSeries.supportEdges(upTo: 240) == [10, 20, 50, 100, 200, 240])
        #expect(SQLiteStore.CountSeries.supportEdges(upTo: 5) == [5])
        // Lokaler Exponent: N verdreifacht sich bei zehnfacher Kante, α = ln 3 / ln 10; vor dem
        // ersten Fund und am ersten Fund kein Wert.
        let grid = SQLiteStore.CountSeries(complete: 10_000, points: [.init(edge: 100, count: 0), .init(edge: 1_000, count: 4),
                                                                        .init(edge: 10_000, count: 12)])
        #expect(grid.localExponents.count == 3)
        #expect(grid.localExponents[0] == nil && grid.localExponents[1] == nil)
        #expect(abs((grid.localExponents[2] ?? 0) - log(3) / log(10)) < 1e-12)
        // Exakt c · X^α: die Anpassung findet c und α wieder; mit festem ½ nur c.
        let power = SQLiteStore.CountSeries(complete: 10_000, points: [10, 100, 1_000, 10_000].map {
            .init(edge: $0, count: Int((3_000 * pow(Double($0), 0.5)).rounded()))
        })
        let free = try #require(power.powerFit())
        #expect(abs(free.exponent - 0.5) < 1e-3 && abs(free.factor / 3_000 - 1) < 1e-2)
        #expect(abs(try #require(power.powerFit(exponent: 0.5)).factor / 3_000 - 1) < 1e-3)
        #expect(abs((grid.powerFit()?.exponent ?? 0) - log(3) / log(10)) < 1e-12)
        #expect(SQLiteStore.CountSeries(complete: 10, points: [.init(edge: 10, count: 0)]).powerFit() == nil)
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        var results: [SQLiteStore.CountSeries] = []
        var reference: [Brick] = []
        for (algorithm, mode) in [(EulerCore.Algorithm.gaussian, EulerCore.Mode.direct), (.bruteForce, .sidePairs)] {
            let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: algorithm, mode: mode, rangeSize: 250)
            _ = try await StoredSearch(url: url, configuration: configuration).run(profileName: "Zählung", addOns: .init()) { _ in }
            let store = try SQLiteStore(url: url)
            let series = try #require(try store.series(configuration.contract.series))
            let counts = try store.countSeries(series: series)
            let bricks = try store.bricks(series: series.name)
            #expect(counts.complete == 1_000 && counts.points.last?.count == series.bricks)
            for point in counts.points {
                #expect(point.count == bricks.count { $0.a <= point.edge })
            }
            // Der kleinste primitive Euler-Ziegel hat die größte Kante 240.
            #expect(counts.points.first { $0.edge == 200 }?.count == 0)
            #expect(try #require(counts.points.first { $0.edge == 500 }).count >= 1)
            results.append(counts)
            reference = bricks
        }
        #expect(results[0] == results[1])

        // Mit Lücke endet die Zählreihe davor; ohne abgedeckte Untergrenze gibt es keine.
        let gapped = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, mode: .direct,
                                                 rangeSize: 250, selection: [1...300, 500...1_000])
        _ = try await StoredSearch(url: url, configuration: gapped).run(profileName: "Lücke", addOns: .init()) { _ in }
        let late = try EulerCore.Configuration(from: 1, to: 400, algorithm: .euclid, mode: .sidePairs,
                                               rangeSize: 250, selection: [100...400])
        _ = try await StoredSearch(url: url, configuration: late).run(profileName: "Spät", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let gappedCounts = try store.countSeries(series: try #require(try store.series(gapped.contract.series)))
        #expect(gappedCounts.complete == 300 && gappedCounts.points.map(\.edge) == [10, 20, 50, 100, 200, 300])
        #expect(gappedCounts.points.last?.count == reference.count { $0.a <= 300 })
        let lateCounts = try store.countSeries(series: try #require(try store.series(late.contract.series)))
        #expect(lateCounts.complete == nil && lateCounts.points.isEmpty)
        // Über alle Ziegel bis zur größten vollständigen Reihe ab 1; gleiche Funde ergeben gleiche Werte.
        #expect(try store.countAll() == results[0])
    }

    /// Alle Suchwege mit Standardoptionen; die direkte Brute Force mit kleinerer Grenze.
    static let paths = EulerCore.Path.all

    @Test("Teillauf und Fortsetzung ergeben die primitiven Ziegel des Gesamtlaufs", arguments: paths)
    func resume(path: EulerCore.Path) async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let upper = path.algorithm == .bruteForce && path.mode == .direct ? 700 : 1_000
        let full = try EulerCore.Configuration(from: 44, to: upper, algorithm: path.algorithm, mode: path.mode, rangeSize: 37)

        // Lauf 1 deckt nur einen Teil ab, wie nach einem Abbruch.
        let partial = try EulerCore.Configuration(from: 44, to: upper, algorithm: path.algorithm, mode: path.mode,
                                                   rangeSize: 37, selection: [200...300, 500...600])
        let first = try StoredSearch(url: url, configuration: partial)
        #expect(first.missing == [200...300, 500...600])
        let firstRun = try #require(try await first.run(profileName: "Teil", addOns: .init()) { _ in })
        #expect(firstRun.status == .finished)
        // Lücken vor dem ersten Bereich und zwischen den Bereichen; offen bis zur größten Kante.
        let gapped = try #require(try SQLiteStore(url: url).series(partial.contract.series))
        #expect(gapped.gaps == 2 && gapped.openEdges == 600 - 44 + 1 - 202)
        #expect(try SQLiteStore(url: url).gaps(series: gapped) == [44...199, 301...499])

        let second = try StoredSearch(url: url, configuration: full)
        #expect(second.coverage.ranges == [200...300, 500...600])
        #expect(second.missing == [44...199, 301...499, 601...upper])
        var delivered: [ClosedRange<Edge>] = []
        let secondRun = try #require(try await second.run(profileName: "Rest", addOns: .init()) { delivered.append($0.edges) })
        #expect(delivered.allSatisfy { range in second.missing.contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } })

        let reopened = try SQLiteStore(url: url)
        #expect(try reopened.coverage(for: full.contract).missing(in: full.edges).isEmpty)
        let closed = try #require(try reopened.series(full.contract.series))
        #expect(closed.gaps == 0 && closed.openEdges == 0 && closed.edges == upper - 43)
        #expect(try reopened.gaps(series: closed).isEmpty)
        let expected = try await searchAll(full).bricks.filter(\.isPrimitive)
        let stored = try reopened.bricks(series: full.contract.series)
        #expect(stored == expected)
        #expect(stored.contains { $0.a == 240 && $0.b == 117 && $0.c == 44 })
        let runs = try reopened.runs()
        #expect(runs.map(\.id) == [firstRun.id, secondRun.id])
        #expect(runs.map(\.status) == [.finished, .finished])
        #expect(runs.map(\.profileName) == ["Teil", "Rest"])
        #expect(runs.allSatisfy { $0.contract.series == full.contract.series && $0.seconds != nil })
        #expect(runs.first?.contract == partial.contract)
        let firstRanges = try reopened.ranges(series: full.contract.series).filter { $0.run == firstRun.id }.map(\.edges)
        #expect(firstRanges.allSatisfy { range in [200...300, 500...600].contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } })
        #expect(try StoredSearch(url: url, configuration: full).remaining == nil)
    }

    @Test("Größere Obergrenze ergänzt nur neue Bereiche; anderer Vertrag bildet eine eigene Reihe")
    func extendAndSeparateSeries() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let small = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 500, algorithm: .euclid, rangeSize: 100))
        try await small.run(profileName: "klein", addOns: .init()) { _ in }
        let large = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100))
        #expect(large.missing == [501...1_000])

        // Andere Optionen bzw. ein anderer Suchweg: neue Reihe, unabhängig von der ersten.
        let berggren = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, options: ["generator": "berggren"], rangeSize: 250)
        let other = try StoredSearch(url: url, configuration: berggren)
        #expect(other.missing == [1...1_000])
        try await other.run(profileName: "berggren", addOns: .init()) { _ in }
        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, mode: .direct, rangeSize: 1_000)
        try await StoredSearch(url: url, configuration: gauss).run(profileName: "gauss", addOns: .init()) { _ in }

        let store = try SQLiteStore(url: url)
        let series = try store.series()
        #expect(series.map(\.name) == [small.configuration.contract.series, berggren.contract.series, gauss.contract.series])
        #expect(series.map(\.ranges) == [1, 1, 1] && series.map(\.edges) == [500, 1_000, 1_000])
        #expect(series.map(\.upperEdge) == [500, 1_000, 1_000])
        #expect(try store.ranges(series: berggren.contract.series).map(\.edges) == [1...1_000])
        let expected = try await searchAll(gauss).bricks.filter(\.isPrimitive)
        #expect(try store.bricks(series: berggren.contract.series) == expected)
        #expect(try store.bricks(series: gauss.contract.series) == expected)
        // Jeder Ziegel steht einmal in `bricks`, die Funde je Reihe getrennt.
        #expect(try storedBricks(url) == expected)
        #expect(try store.series("2") == series[1])
        #expect(try store.series(gauss.contract.series) == series[2])
        #expect(try store.series("9") == nil)
    }

    @Test("Die Paketgröße hinterlässt keine Spur: gleiche Bereiche und Funde bei Paketgröße 1 und 10.000")
    func packageSizeLeavesNoTrace() async throws {
        var results: [(ranges: [ClosedRange<Edge>], bricks: [Brick])] = []
        for size in [1, 10_000] {
            let url = temporaryStoreURL()
            defer { removeStore(url) }
            let configuration = try EulerCore.Configuration(from: 1, to: 2_000, algorithm: .gaussian, workers: 3, rangeSize: size)
            try await StoredSearch(url: url, configuration: configuration).run(profileName: "Paketgröße", addOns: .init()) { _ in }
            let store = try SQLiteStore(url: url)
            let series = configuration.contract.series
            results.append((try store.ranges(series: series).map(\.edges), try store.bricks(series: series)))
        }
        #expect(results[0].ranges == [1...2_000] && results[1].ranges == [1...2_000])
        #expect(results[0].bricks == results[1].bricks && !results[0].bricks.isEmpty)
    }

    @Test("Abbruch schließt den Lauf mit Status cancelled; Bereiche bleiben erhalten")
    func cancellation() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let stored = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100))
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await stored.run(profileName: "Abbruch", addOns: .init()) { _ in
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let reopened = try SQLiteStore(url: url)
        #expect(try reopened.runs().map(\.status) == [.cancelled])
        #expect(try reopened.ranges(series: stored.configuration.contract.series).reduce(0) { $0 + $1.edges.count } == 300)
        #expect(try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100)).missing.count >= 1)
    }

    @Test("Gleichzeitige Läufe derselben Reihe rechnen getrennte Bereiche; Abbruch gibt frei")
    func concurrentRunsReserveRanges() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let first = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 600, rangeSize: 100))
        var inner: [ClosedRange<Edge>] = []
        var started = false
        try await first.run(profileName: "erstes Fenster", addOns: .init()) { _ in
            guard !started else { return }
            started = true
            // Während das erste Fenster rechnet, setzt ein zweites dieselbe Reihe bis 1.000 fort.
            let second = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100))
            #expect(second.missing == [601...1_000])
            let run = try await second.run(profileName: "zweites Fenster", addOns: .init()) { inner.append($0.edges) }
            #expect(run?.status == .finished)
        }
        #expect(inner.min { $0.lowerBound < $1.lowerBound }?.lowerBound == 601)
        let full = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100)
        #expect(try StoredSearch(url: url, configuration: full).remaining == nil)

        // Ein abgebrochener Lauf gibt seine nicht gesicherten Bereiche wieder frei.
        let other = try EulerCore.Configuration(from: 1, to: 500, algorithm: .euclid, rangeSize: 100)
        await #expect(throws: CancellationError.self) {
            try await StoredSearch(url: url, configuration: other).run(profileName: "Abbruch", addOns: .init()) { _ in
                throw CancellationError()
            }
        }
        #expect(try StoredSearch(url: url, configuration: other).missing.reduce(0) { $0 + $1.count } >= 400)
    }

    @Test("Laufender Suchlauf eines anderen Prozesses reserviert seine Bereiche, bis er seine Sperre freigibt")
    func runningRunsReserveAcrossProcesses() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let full = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100)
        do {
            // Eine zweite Verbindung mit eigenem Lauf steht für einen anderen Prozess, etwa die CLI:
            // Die Reservierung dieses Prozesses kennt ihren Lauf nicht, nur die Ablage.
            let foreign = try SQLiteStore(url: url)
            let part = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 100)
            try foreign.begin(RunRecord(profileName: "CLI", contract: part.contract,
                                        execution: .init(configuration: part, addOns: .init())))
            let search = try StoredSearch(url: url, configuration: full)
            #expect(search.missing == [501...1_000])
            var computed: [ClosedRange<Edge>] = []
            let run = try await search.run(profileName: "GUI", addOns: .init()) { computed.append($0.edges) }
            #expect(run?.execution?.selection == [501...1_000])
            #expect(computed.allSatisfy { $0.lowerBound >= 501 })
            // Nichts mehr zu rechnen, aber nicht vollständig: Den Rest rechnet der andere Prozess.
            let busy = try StoredSearch(url: url, configuration: full)
            #expect(busy.remaining == nil && busy.isReservedElsewhere)
        }
        #expect(try !StoredSearch(url: url, configuration: try .init(from: 1, to: 1_000, rangeSize: 100, selection: [501...1_000])).isReservedElsewhere)
        // Ohne Halter gilt der fremde Lauf als unerwartet beendet und reserviert nichts mehr.
        #expect(try StoredSearch(url: url, configuration: full).missing == [1...500])
    }

    @Test("Sicherung während eines offenen Laufs: eigenständige, gleiche Datei; Ziel wird nur auf Wunsch und nur geschlossen ersetzt, sich selbst zu sichern gelingt")
    func backup() async throws {
        let url = temporaryStoreURL()
        let copy = temporaryStoreURL()
        defer { removeStore(url); removeStore(copy) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let open = RunRecord(profileName: "offen", contract: configuration.contract,
                             execution: .init(configuration: configuration, addOns: .init()))
        try store.begin(open)

        try store.backup(to: copy)
        #expect(!FileManager.default.fileExists(atPath: copy.path + "-wal"))
        #expect(try storedInt(copy, "SELECT COUNT(*) FROM pragma_integrity_check WHERE integrity_check = 'ok'") == 1)
        #expect(try storedBricks(copy) == storedBricks(url))
        do {
            let restored = try SQLiteStore(url: copy)
            #expect(try restored.series().map(\.name) == store.series().map(\.name))
            #expect(try restored.runs().map(\.id) == store.runs().map(\.id))
            // Solange eine andere Verbindung die Sicherung offen hat, bleibt sie unverändert.
            try store.begin(RunRecord(profileName: "später", contract: configuration.contract,
                                      execution: .init(configuration: configuration, addOns: .init())))
            #expect(throws: SQLiteStore.BackupError.self) { try store.backup(to: copy, replacing: true) }
            #expect(try restored.runs().count == 2)
        }

        #expect(throws: SQLiteStore.BackupError.self) { try store.backup(to: copy) }
        // Auf sich selbst gesichert ist die Datenbank schon; der Inhalt bleibt gleich.
        let bricks = try storedBricks(url)
        try store.backup(to: url)
        try store.backup(to: url, replacing: true)
        #expect(try storedBricks(url) == bricks)
        // Begleitdateien der ersetzten Datei bleiben weder neben der Sicherung noch unter freiem Namen.
        try Data("alte WAL".utf8).write(to: URL(fileURLWithPath: copy.path + "-wal"))
        try store.backup(to: copy, replacing: true)
        #expect(!FileManager.default.fileExists(atPath: copy.path + "-wal"))
        let folder = copy.deletingLastPathComponent()
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.contains(copy.lastPathComponent) && $0.contains("-alt-") }
        #expect(leftovers.isEmpty)
        #expect(try SQLiteStore(url: copy).runs().count == 3)
    }

    @Test("Zeitbudget beendet den Lauf wie Stop; die Fortsetzung rechnet den Rest")
    func timeBudget() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 5_000, rangeSize: 100)
        let stored = try StoredSearch(url: url, configuration: configuration)
        let delivered = Mutex(0)
        let search = Task {
            try await stored.run(profileName: "Budget", addOns: .init()) { _ in
                delivered.withLock { $0 += 1 }
                try await Task.sleep(for: .milliseconds(200))
            }
        }
        // Erst nach den ersten Batches messen, damit eine ausgelastete Testmaschine nichts verfälscht.
        while delivered.withLock({ $0 }) < 2 { try await Task.sleep(for: .milliseconds(10)) }
        // Verdrahtung wie in CLI und GUI: Nach Ablauf wird der Lauf abgebrochen.
        #expect(await TimeBudget.wait(seconds: 1, control: nil))
        search.cancel()
        await #expect(throws: CancellationError.self) { try await search.value }

        let reopened = try SQLiteStore(url: url)
        #expect(try reopened.runs().map(\.status) == [.cancelled])
        let rest = try StoredSearch(url: url, configuration: configuration)
        #expect(!rest.missing.isEmpty && rest.missing != [1...5_000])
        let run = try await rest.run(profileName: "Rest", addOns: .init()) { _ in }
        #expect(run?.status == .finished)
        #expect(try StoredSearch(url: url, configuration: configuration).remaining == nil)

        // Ein abgebrochener Wächter meldet kein erreichtes Budget.
        let watcher = Task { await TimeBudget.wait(seconds: 60, control: nil) }
        watcher.cancel()
        #expect(await watcher.value == false)
    }

    @Test("Widersprüchliche oder fremde Datenbanken werden abgelehnt", arguments: [
        "INSERT INTO ranges (series_id, start_edge, end_edge, run_id) SELECT series_id, 150, 160, id FROM runs",
        "UPDATE ranges SET end_edge = 200",
        "INSERT INTO bricks (a, b, c) VALUES (480, 234, 88)",
        "INSERT INTO ranges (series_id, start_edge, end_edge, run_id) VALUES (1, 2000, 2100, '00000000-0000-0000-0000-000000000000')",
        "INSERT INTO findings (series_id, a, b, c) VALUES (7, 240, 117, 44)",
        "UPDATE runs SET options = 'generator=berggren'",
        "PRAGMA user_version = 2",
        "PRAGMA user_version = 99",
        "PRAGMA application_id = 1"
    ])
    func rejectsInconsistentStores(sql: String) async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let stored = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100))
        try await stored.run(profileName: "gültig", addOns: .init()) { _ in }
        _ = try SQLiteStore(url: url)
        try manipulate(url, sql)
        #expect(throws: StoreError.self) { try SQLiteStore(url: url) }
    }

    @Test("Läufe tragen den Git-Stand des Builds")
    func gitRevision() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let revision = try #require(EulerCore.gitRevision)
        #expect(!revision.isEmpty)
        let stored = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 300, rangeSize: 100))
        let run = try #require(try await stored.run(profileName: "git", addOns: .init()) { _ in })
        #expect(run.gitRevision == revision)
        #expect(try SQLiteStore(url: url).runs().map(\.gitRevision) == [revision])
    }

    @Test("Läufe tragen Ausführungsparameter, Rechner und Dauer je Bereich")
    func executionData() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, workers: 2, rangeSize: 100,
                                                         selection: [1...300, 601...1_000])
        let addOns = EulerCore.AddOns(enabled: true, cancellation: true, sidePairCapacity: 8)
        let run = try #require(try await StoredSearch(url: url, configuration: configuration).run(profileName: "Messung", addOns: addOns) { _ in })
        let execution = RunRecord.Execution(workers: 2, rangeSize: 100, selection: [1...300, 601...1_000],
                                                 addOns: "cancellation,sidePairCapacity=8", priority: .foreground)
        #expect(run.execution == execution)
        #expect(run.host == .current)
        #expect(RunRecord.Execution.text(.init()) == "-")
        #expect(try SQLiteStore(url: url).runs() == [run])
        let nulls = try storedInt(url, "SELECT COUNT(*) FROM ranges WHERE seconds IS NULL OR seconds < 0")
        #expect(nulls == 0)
    }

    @Test("Migration 3 → 4: ältere Läufe und Bereiche behalten ihren Bestand, neue Angaben sind unbekannt")
    func migratesVersion3() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "alt", addOns: .init()) { _ in }
        // Stand von Schemaversion 3 herstellen: neue Spalten entfernen.
        let columns = ["workers", "range_size", "selection", "add_ons", "build", "host_model", "host_cores", "os_version",
                       "priority"]
        try manipulate(url, (columns.map { "ALTER TABLE runs DROP COLUMN \($0);" }
                             + ["ALTER TABLE ranges DROP COLUMN seconds;", "ALTER TABLE ranges DROP COLUMN brick_count;",
                                "ALTER TABLE ranges DROP COLUMN brick_hash;", "DROP TABLE external_checks;", "DROP TABLE package_times;", "ALTER TABLE checks DROP COLUMN seconds;",
                                "PRAGMA user_version = 3;"]).joined(separator: "\n"))
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        let old = try #require(try store.runs().first)
        #expect(old.execution == nil && old.host == nil)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM ranges WHERE seconds IS NULL") == 1)
        let continued = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 100)
        let run = try #require(try await StoredSearch(store: store, configuration: continued).run(profileName: "neu", addOns: .init()) { _ in })
        #expect(run.execution?.selection == [301...500])
    }

    @Test("Ein beendeter Lauf hält die Verbindung nicht mehr; der nächste Zugriff findet keine Sperre")
    func runReleasesStore() async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
        for _ in 0..<20 {
            let url = temporaryStoreURL()
            defer { removeStore(url) }
            weak var released: SQLiteStore?
            try await {
                let store = try SQLiteStore(url: url)
                released = store
                try await StoredSearch(store: store, configuration: configuration).run(profileName: "lauf", addOns: .init()) { _ in }
            }()
            #expect(released == nil)
        }
    }

    @Test("Migration 6 → 7: Brute-Force-Reihen ohne lowerBound umbenennen oder zusammenführen")
    func migratesVersion6() async throws {
        /// Legt eine Reihe ohne Achse `lowerBound` an (wie vor deren Einführung) und daneben die heutige Reihe.
        func prepare(_ url: URL) async throws -> EulerCore.Configuration {
            let full = try EulerCore.Configuration(from: 1, to: 600, algorithm: .bruteForce, mode: .direct, rangeSize: 100)
            let old = try EulerCore.Configuration(from: 1, to: 600, algorithm: .bruteForce, mode: .direct, rangeSize: 100,
                                                  selection: [1...300])
            try await StoredSearch(url: url, configuration: old).run(profileName: "alt", addOns: .init()) { _ in }
            let sidePairs = try EulerCore.Configuration(from: 1, to: 200, algorithm: .bruteForce, mode: .sidePairs, rangeSize: 100)
            try await StoredSearch(url: url, configuration: sidePairs).run(profileName: "alt", addOns: .init()) { _ in }
            try manipulate(url, """
                UPDATE series SET options = replace(options, 'lowerBound=off,', '');
                UPDATE runs SET options = replace(options, 'lowerBound=off,', '');
                """)
            let new = try EulerCore.Configuration(from: 1, to: 600, algorithm: .bruteForce, mode: .direct, rangeSize: 100,
                                                  selection: [201...600])
            try await StoredSearch(url: url, configuration: new).run(profileName: "neu", addOns: .init()) { _ in }
            try manipulate(url, "DROP TABLE package_times;\nDROP TABLE external_checks;\nALTER TABLE ranges DROP COLUMN brick_count;\nALTER TABLE ranges DROP COLUMN brick_hash;\nPRAGMA user_version = 6")
            return full
        }

        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let full = try await prepare(url)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM series") == 3)
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        let series = try store.series()
        #expect(series.count == 2)
        #expect(series.allSatisfy { $0.options.values["lowerBound"] == "off" })
        let merged = try #require(try store.series(full.contract.series))
        #expect(merged.edges == 600 && merged.upperEdge == 600)
        let ranges = try store.ranges(series: full.contract.series).map(\.edges)
        #expect(zip(ranges, ranges.dropFirst()).allSatisfy { $0.upperBound < $1.lowerBound })
        #expect(try store.bricks(series: full.contract.series) == (try await searchAll(full).bricks.filter(\.isPrimitive)))
        #expect(try store.runs().count == 3)
        #expect(try store.runs().allSatisfy { $0.contract.options.values["lowerBound"] == "off" })
        #expect(try StoredSearch(store: store, configuration: full).remaining == nil)

        // Abweichende Funde in gemeinsam abgedeckten Kanten: Migration abgelehnt, Datei bleibt auf Version 6.
        let broken = temporaryStoreURL()
        defer { removeStore(broken) }
        _ = try await prepare(broken)
        try manipulate(broken, """
            DELETE FROM findings WHERE a = 240 AND b = 117 AND c = 44
              AND series_id = (SELECT id FROM series WHERE path = 'brute-force/direct' AND options NOT LIKE '%lowerBound%')
            """)
        #expect(throws: StoreError.self) { try SQLiteStore(url: broken) }
        #expect(try storedInt(broken, "PRAGMA user_version") == 6)
    }

    @Test("Paketzeiten: ein Eintrag je Paket, Summen wie Bereiche und Funde (Experiment Paketzeiten)")
    func packageTimes() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Pakete", addOns: .init()) { _ in }
        #expect(try storedInt(url, "SELECT COUNT(*) FROM package_times") == 10)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM ranges") == 1)
        #expect(try storedInt(url, "SELECT SUM(bricks) FROM package_times") == storedInt(url, "SELECT COUNT(*) FROM findings"))
        #expect(try storedInt(url, "SELECT SUM(end_edge - start_edge + 1) FROM package_times") == 1_000)
        // Rechenzeit in Mikrosekunden, damit die Summen ganzzahlig vergleichbar sind.
        #expect(try storedInt(url, "SELECT CAST(ROUND(SUM(seconds) * 1e6) AS INTEGER) FROM package_times")
                == storedInt(url, "SELECT CAST(ROUND(SUM(seconds) * 1e6) AS INTEGER) FROM ranges"))
    }

    @Test("Prüfsumme je Bereich: addierbar, beim Vereinigen fortgeschrieben, Verlust erkannt")
    func rangeChecksum() async throws {
        let bricks = try [Brick(a: 240, b: 117, c: 44), Brick(a: 275, b: 252, c: 240), Brick(a: 693, b: 480, c: 140)]
            .map { try #require($0) }
        #expect(BrickChecksum(bricks) == BrickChecksum(bricks.reversed()))
        #expect(BrickChecksum(bricks.prefix(1)) + BrickChecksum(bricks.dropFirst()) == BrickChecksum(bricks))
        #expect(BrickChecksum(bricks).count == 3 && BrickChecksum(bricks.prefix(2)) != BrickChecksum(bricks.suffix(2)))

        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let series = try #require(try store.series().first)
        let stored = try store.bricks(series: configuration.contract.series)
        // Zehn Pakete zu einem Bereich vereinigt; Anzahl und Hash der Pakete aufsummiert.
        #expect(try storedInt(url, "SELECT COUNT(*) FROM ranges") == 1)
        #expect(try storedInt(url, "SELECT brick_count FROM ranges") == stored.count)
        #expect(series.damagedRanges == 0)
        try manipulate(url, "DELETE FROM findings WHERE a = 240")
        #expect(try store.checksumMismatches(seriesID: series.id) == [1...1_000])
        #expect(try store.series().first?.damagedRanges == 1)
        try manipulate(url, "INSERT INTO findings SELECT id, 240, 117, 44 FROM series")
        #expect(try store.series().first?.damagedRanges == 0)
    }

    @Test("Migration 7 → 8: Prüfsummen der Bereiche aus den Funden nachgerechnet")
    func migratesVersion7() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100,
                                                        selection: [1...400, 601...1_000])
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "alt", addOns: .init()) { _ in }
        try manipulate(url, "DROP TABLE package_times;\nDROP TABLE external_checks;\nALTER TABLE ranges DROP COLUMN brick_count;\nALTER TABLE ranges DROP COLUMN brick_hash;\nPRAGMA user_version = 7;")
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        let series = try #require(try store.series().first)
        #expect(series.damagedRanges == 0)
        let bricks = try store.bricks(series: configuration.contract.series)
        #expect(try storedInt(url, "SELECT SUM(brick_count) FROM ranges") == bricks.count)
    }

    @Test("Migration 10 → 11: bestandene Prüfzeilen eines Laufs je zusammenhängendem Bereich vereinigt")
    func migratesVersion10() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        let checker = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, rangeSize: 100)
        try await StoredCheck(store: SQLiteStore(url: url), reference: configuration.contract.series, checker: checker)
            .run(profileName: "Prüfung", addOns: .init()) { _ in }
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks") == 1)
        // Prüfzeilen wie vor Schemaversion 11: eine je Paket, dazu eine Abweichung mitten im Lauf.
        try manipulate(url, """
            DROP INDEX checks_run;
            WITH RECURSIVE k(n) AS (SELECT 0 UNION ALL SELECT n + 1 FROM k WHERE n < 9)
            INSERT INTO checks (run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)
            SELECT c.run_id, c.series_id, 100 * n + 1, 100 * n + 100, CASE WHEN n = 4 THEN 'mismatch' ELSE 'matched' END,
                   1, 0, 0, 0.5 FROM checks c, k;
            DELETE FROM checks WHERE start_edge = 1 AND end_edge = 1000;
            PRAGMA user_version = 10;
            """)
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        #expect(try storedInt(url, "SELECT COUNT(*) FROM sqlite_master WHERE name = 'checks_run'") == 1)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks") == 3)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks WHERE start_edge = 1 AND end_edge = 400 AND result = 'matched' AND stored = 4") == 1)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks WHERE start_edge = 401 AND end_edge = 500 AND result = 'mismatch'") == 1)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks WHERE start_edge = 501 AND end_edge = 1000 AND stored = 5") == 1)
        #expect(try storedInt(url, "SELECT CAST(SUM(seconds) * 10 AS INTEGER) FROM checks") == 50)
        let series = try #require(try store.series().first)
        #expect(series.checkRuns == 1 && series.mismatchedEdges == 100 && series.checksPerEdge == 1...1)
    }

    @Test("Freier Platz der Datei: nach Löschen sichtbar, nach VACUUM fast keiner")
    func fileSpace() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        #expect(try SQLiteStore(url: url).fileSpace().freeShare < 0.25)
        // Wie nach einer Migration, die viele Zeilen vereinigt: Die Seiten bleiben, werden aber frei.
        try manipulate(url, """
            CREATE TABLE ballast AS WITH RECURSIVE k(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM k WHERE n < 5000)
            SELECT n, hex(randomblob(200)) AS x FROM k;
            DROP TABLE ballast;
            """)
        let freed = try SQLiteStore(url: url).fileSpace()
        #expect(freed.freeShare >= 0.25 && freed.freeBytes < freed.bytes)
        try manipulate(url, "VACUUM")
        let compact = try SQLiteStore(url: url).fileSpace()
        #expect(compact.freeBytes == 0 && compact.bytes < freed.bytes)
    }

    @Test("Migration 5 → 6: ältere Läufe ohne Priorität, neue Läufe mit Priorität")
    func migratesVersion5() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "alt", addOns: .init()) { _ in }
        try manipulate(url, "ALTER TABLE runs DROP COLUMN priority;\nDROP TABLE package_times;\nDROP TABLE external_checks;\nALTER TABLE ranges DROP COLUMN brick_count;\nALTER TABLE ranges DROP COLUMN brick_hash;\nPRAGMA user_version = 5;")
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        let old = try #require(try store.runs().first)
        #expect(old.execution != nil && old.execution?.priority == nil)
        let continued = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 100, priority: .idle)
        let run = try #require(try await StoredSearch(store: store, configuration: continued).run(profileName: "neu", addOns: .init()) { _ in })
        #expect(run.execution?.priority == .idle)
        #expect(try store.runs().last?.execution?.priority == .idle)
    }

    @Test("Migration 4 → 5: Reihe über Spalten eindeutig, Funde und Prüfungen ohne Bereichsverweis, Bereiche vereinigt")
    func migratesVersion4() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        // Ablage in Schemaversion 4 von Hand anlegen: eine Reihe, zwei angrenzende Bereiche eines Laufs,
        // ein Fund, eine Prüfung.
        let run = "00000000-0000-0000-0000-000000000001"
        let check = "00000000-0000-0000-0000-000000000002"
        let continued = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 100)
        let contract = continued.contract
        let options = SQLiteStore.optionsText(contract.options)
        try manipulate(url, """
            PRAGMA application_id = \(SQLiteStore.applicationID);
            PRAGMA user_version = 4;
            CREATE TABLE meta (key VARCHAR(64) PRIMARY KEY, value TEXT NOT NULL);
            CREATE TABLE series (id INTEGER PRIMARY KEY, name VARCHAR(255) NOT NULL UNIQUE, path VARCHAR(64) NOT NULL,
                                 options TEXT NOT NULL, lower_edge BIGINT NOT NULL);
            CREATE TABLE runs (id CHAR(36) PRIMARY KEY, kind VARCHAR(8) NOT NULL, series_id INTEGER NOT NULL REFERENCES series(id),
                               path VARCHAR(64) NOT NULL, options TEXT NOT NULL, lower_edge BIGINT NOT NULL,
                               upper_edge BIGINT NOT NULL, profile_name TEXT NOT NULL, core_version TEXT NOT NULL,
                               git_revision TEXT, started_at VARCHAR(32) NOT NULL, seconds DOUBLE, status VARCHAR(16) NOT NULL,
                               workers INTEGER, range_size BIGINT, selection TEXT, add_ons TEXT, build VARCHAR(8),
                               host_model TEXT, host_cores INTEGER, os_version TEXT);
            CREATE TABLE ranges (series_id INTEGER NOT NULL REFERENCES series(id), start_edge BIGINT NOT NULL,
                                 end_edge BIGINT NOT NULL, run_id CHAR(36) NOT NULL REFERENCES runs(id), seconds DOUBLE,
                                 PRIMARY KEY (series_id, start_edge));
            CREATE TABLE bricks (a BIGINT NOT NULL, b BIGINT NOT NULL, c BIGINT NOT NULL, PRIMARY KEY (a, b, c));
            CREATE TABLE findings (series_id INTEGER NOT NULL, a BIGINT NOT NULL, b BIGINT NOT NULL, c BIGINT NOT NULL,
                                   range_start BIGINT NOT NULL, PRIMARY KEY (series_id, a, b, c),
                                   FOREIGN KEY (a, b, c) REFERENCES bricks(a, b, c),
                                   FOREIGN KEY (series_id, range_start) REFERENCES ranges(series_id, start_edge));
            CREATE TABLE checks (id INTEGER PRIMARY KEY, run_id CHAR(36) NOT NULL REFERENCES runs(id), series_id INTEGER NOT NULL,
                                 start_edge BIGINT NOT NULL, end_edge BIGINT NOT NULL, result VARCHAR(8) NOT NULL,
                                 stored INTEGER NOT NULL, missing INTEGER NOT NULL, extra INTEGER NOT NULL, seconds DOUBLE,
                                 FOREIGN KEY (series_id, start_edge) REFERENCES ranges(series_id, start_edge));
            CREATE TABLE check_differences (check_id INTEGER NOT NULL REFERENCES checks(id), a BIGINT NOT NULL,
                                            b BIGINT NOT NULL, c BIGINT NOT NULL, kind VARCHAR(8) NOT NULL,
                                            PRIMARY KEY (check_id, a, b, c));
            INSERT INTO series VALUES (1, '\(contract.series)', '\(contract.path)', '\(options)', 1);
            INSERT INTO runs (id, kind, series_id, path, options, lower_edge, upper_edge, profile_name, core_version,
                              started_at, seconds, status)
            VALUES ('\(run)', 'search', 1, '\(contract.path)', '\(options)', 1, 300, 'alt',
                    '0.16.0 (21)', '2026-12-20T10:00:00Z', 1, 'finished'),
                   ('\(check)', 'check', 1, 'brute-force/direct', '-', 1, 300, 'Prüfung',
                    '0.16.0 (21)', '2026-12-20T11:00:00Z', 1, 'finished');
            INSERT INTO ranges VALUES (1, 1, 100, '\(run)', 0.2), (1, 101, 300, '\(run)', 0.3);
            INSERT INTO bricks VALUES (240, 117, 44);
            INSERT INTO findings VALUES (1, 240, 117, 44, 101);
            INSERT INTO checks VALUES (1, '\(check)', 1, 1, 300, 'matched', 1, 0, 0, 0.4);
            """)
        let store = try SQLiteStore(url: url)
        #expect(try storedInt(url, "PRAGMA user_version") == Int(SQLiteStore.schemaVersion))
        let series = try #require(try store.series().first)
        #expect(series.name == contract.series)
        // Alte Prüfungen von Brute Force direkt ohne Optionen gelten als Referenz.
        #expect(series.bricks == 1 && series.referenceEdges == 300)
        #expect(try store.ranges(series: series.name).map(\.edges) == [1...300])
        #expect(try store.rangeTimes(run: #require(UUID(uuidString: run)))?.total == 0.5)
        #expect(try store.storedBricks(series: series.name, in: 1...300) == [Brick(a: 240, b: 117, c: 44)].compactMap { $0 })
        #expect(throws: (any Error).self) {
            try manipulate(url, "INSERT INTO series (path, options, lower_edge) SELECT path, options, lower_edge FROM series")
        }
        let next = try #require(try await StoredSearch(store: store, configuration: continued).run(profileName: "neu", addOns: .init()) { _ in })
        #expect(next.execution?.selection == [301...500])
    }

    @Test("Einzelablagen früherer Schemaversionen werden mit Hinweis auf Neurechnen abgelehnt")
    func rejectsOldSchema() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        try await StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 300, rangeSize: 100))
            .run(profileName: "alt", addOns: .init()) { _ in }
        try manipulate(url, "PRAGMA user_version = 2")
        #expect { try SQLiteStore(url: url) } throws: { error in
            (error as? StoreError)?.errorDescription?.contains("neu rechnen") == true
        }
    }

    @Test("Schema erzwingt kanonische, eindeutige Ziegel")
    func schemaConstraints() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let stored = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100))
        try await stored.run(profileName: "gültig", addOns: .init()) { _ in }
        #expect(throws: (any Error).self) { try manipulate(url, "INSERT INTO bricks (a, b, c) VALUES (44, 117, 240)") }
        #expect(throws: (any Error).self) { try manipulate(url, "INSERT INTO bricks (a, b, c) VALUES (240, 117, 44)") }
        #expect(throws: (any Error).self) {
            try manipulate(url, "INSERT INTO findings (series_id, a, b, c) VALUES (1, 240, 117, 44)")
        }
        #expect(throws: (any Error).self) {
            try manipulate(url, "INSERT INTO series (path, options, lower_edge) SELECT path, options, lower_edge FROM series")
        }
        #expect(throws: (any Error).self) {
            try manipulate(url, "INSERT INTO checks (run_id, series_id, start_edge, end_edge, result, stored, missing, extra) SELECT id, 1, 1, 100, 'ok', 0, 0, 0 FROM runs")
        }
        #expect(try SQLiteStore(url: url).bricks(series: stored.configuration.contract.series).count == 5)
    }

    @Test("CLI: --store mit und ohne Pfad, ohne Angabe keine Ablage; Bereichsauswahl erlaubt")
    func cliStore() throws {
        let plain = try CLIOptions.parse(["--ranges", "1-500"])
        #expect(!plain.usesStore && plain.storePath == nil)
        let file = try CLIOptions.parse(["--ranges", "1-500", "--store", "/tmp/x.sqlite"])
        #expect(file.usesStore && file.storePath == "/tmp/x.sqlite")
        let withoutPath = try CLIOptions.parse(["--store", "--ranges", "1-500"])
        #expect(withoutPath.usesStore && withoutPath.storePath == nil && withoutPath.configuration.selection == [1...500])
        let last = try CLIOptions.parse(["--ranges", "1-500", "--store"])
        #expect(last.usesStore && last.storePath == nil)
        let short = try CLIOptions.parse(["--store", "-q", "--ranges", "1-500"])
        #expect(short.usesStore && short.storePath == nil)
        #expect(try CLIOptions.parse(["--ranges", "1-10,50-60", "--store", "/tmp/x.sqlite"]).configuration.selection == [1...10, 50...60])
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--store", "a.sqlite", "--store", "b.sqlite"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--store", "--store"]) }
    }

    @Test("Ablageort: eigener Pfad oder EULERZIEGEL_STORE, ohne beides ein Fehler")
    func location() throws {
        #expect(StoreLocation.fromEnvironment([:]) == nil)
        #expect(StoreLocation.fromEnvironment([StoreLocation.environmentKey: ""]) == nil)
        #expect(throws: StoreError.missingLocation) { try StoreLocation.resolve(path: nil, environment: [:]) }
        #expect(StoreLocation.fromEnvironment([StoreLocation.environmentKey: "/tmp/a.sqlite"])?.path == "/tmp/a.sqlite")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("euler-location-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = try StoreLocation.resolve(path: folder.appendingPathComponent("x.sqlite").path)
        #expect(FileManager.default.fileExists(atPath: folder.path))
        #expect(url.lastPathComponent == "x.sqlite")
    }
}

@Test("Ungültiger Fund verwirft den gesamten Batch", arguments: [
    Brick(uncheckedA: 5, b: 4, c: 3),
    Brick(uncheckedA: 480, b: 234, c: 88)
])
func rejectsInvalidBatch(_ invalid: Brick) throws {
    let url = temporaryStoreURL()
    defer { removeStore(url) }
    let store = try SQLiteStore(url: url)
    let configuration = try EulerCore.Configuration(from: 1, to: 500)
    let run = RunRecord(profileName: "Negativtest", contract: configuration.contract)
    try store.begin(run)
    let valid = try #require(Brick(a: 240, b: 117, c: 44))
    let batch = EulerCore.Batch(edges: 1...500, bricks: [valid, invalid], tripletCount: nil,
                                contract: configuration.contract, elapsed: .zero)
    #expect(throws: StoreError.self) { try store.record(batch, packages: [], run: run.id) }
    for table in ["bricks", "findings", "ranges"] {
        #expect(try storedInt(url, "SELECT COUNT(*) FROM \(table)") == 0)
    }
}

@Suite("Laufsperre", .timeLimit(.minutes(1)))
struct RunLockTests {
    private func begun(_ url: URL) throws -> (store: SQLiteStore, run: RunRecord) {
        let store = try SQLiteStore(url: url)
        let run = RunRecord(profileName: "Sperre", contract: try EulerCore.Configuration(from: 1, to: 500).contract)
        try store.begin(run)
        return (store, run)
    }

    @Test("Ein laufender Lauf gilt auch für eine zweite Verbindung als laufend")
    func heldAcrossConnections() throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let (store, run) = try begun(url)
        #expect(try SQLiteStore(url: url).runs().first?.status == .running)
        try store.finish(run: run.id, seconds: 1, status: .finished)
        #expect(try SQLiteStore(url: url).runs().first?.status == .finished)
        let lockFiles = try FileManager.default.contentsOfDirectory(atPath: RunLock.directory(for: url).path)
        #expect(lockFiles.isEmpty)
    }

    @Test("Ein Lauf ohne Halter erscheint als unerwartet beendet")
    func orphanedRun() throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        // Wie beim Prozessende: Die Verbindung endet ohne Abschluss, die Sperre wird frei.
        _ = try begun(url)
        #expect(try SQLiteStore(url: url).runs().first?.status == .interrupted)
        // Eine verwaiste Sperrdatei (etwa nach `kill -9`) wird beim Lesen entfernt.
        let orphan = UUID()
        let descriptor = try RunLock.acquire(run: orphan, store: url)
        close(descriptor)
        #expect(!RunLock.isHeld(run: orphan, store: url))
        #expect(try FileManager.default.contentsOfDirectory(atPath: RunLock.directory(for: url).path).isEmpty)
    }
}

@Test("Parallele Leser sehen nur den endgültigen Laufstatus", arguments: [true, false])
func isolatedTransaction(commit: Bool) throws {
    let url = temporaryStoreURL()
    defer { removeStore(url) }
    let store = try SQLiteStore(url: url)
    let run = RunRecord(profileName: "Isolation", contract: try EulerCore.Configuration(from: 1, to: 500).contract)
    try store.begin(run)
    let started = DispatchSemaphore(value: 0)
    let finished = DispatchSemaphore(value: 0)
    do {
        try store.transaction {
            try store.finish(run: run.id, seconds: 1, status: .finished)
            Thread.detachNewThread {
                defer { finished.signal() }
                started.signal()
                let status = try? store.runs().first?.status
                // `finish` gibt die Laufsperre in jedem Fall frei; ohne Commit bleibt `running` ohne Halter.
                #expect(status == (commit ? .finished : .interrupted))
            }
            #expect(started.wait(timeout: .now() + 5) == .success)
            #expect(finished.wait(timeout: .now() + 0.05) == .timedOut)
            if !commit { throw CancellationError() }
        }
    } catch is CancellationError {
        #expect(!commit)
    }
    #expect(finished.wait(timeout: .now() + 5) == .success)
}

@Test("Schreibfehler und fehlgeschlagener Laufabschluss bleiben gemeinsam sichtbar", .timeLimit(.minutes(1)))
func failedCompletion() async throws {
    let url = temporaryStoreURL()
    defer { removeStore(url) }
    let search = try StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 500))
    try manipulate(url, """
        CREATE TRIGGER reject_batch BEFORE INSERT ON ranges BEGIN SELECT RAISE(ABORT, 'Batchfehler'); END;
        CREATE TRIGGER reject_finish BEFORE UPDATE ON runs BEGIN SELECT RAISE(ABORT, 'Statusfehler'); END;
        """)
    do {
        // Berechnet wird vor dem Sichern; der Schreibfehler beendet den Lauf beim Abschluss.
        try await search.run(profileName: "Fehler", addOns: .init()) { _ in }
        Issue.record("Abschlussfehler fehlt")
    } catch let error as SQLiteStore.CompletionError {
        #expect(error.localizedDescription.contains("Batchfehler"))
        #expect(error.localizedDescription.contains("Statusfehler"))
    }
    #expect(try storedInt(url, "SELECT COUNT(*) FROM ranges") == 0)
}
