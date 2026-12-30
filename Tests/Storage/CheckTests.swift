import Foundation
import SQLite3
import Testing
@testable import EulerZiegelCore

/// Kurzform für einen bekannten Ziegel.
private func brick(_ a: Edge, _ b: Edge, _ c: Edge) throws -> Brick {
    try #require(Brick(a: a, b: b, c: c))
}

@Suite("Prüfergebnis je Bereich")
struct SearchCheckTests {
    @Test("Übereinstimmung, fehlende und überzählige Ziegel; Reihenfolge ohne Einfluss")
    func compare() throws {
        let first = try brick(240, 117, 44)
        let second = try brick(275, 252, 240)
        let match = CheckResult(edges: 1...300, stored: [first, second], found: [second, first])
        #expect(match.isMatch && match.stored == 2)

        let missing = CheckResult(edges: 1...300, stored: [first], found: [second, first])
        #expect(!missing.isMatch && missing.missing == [second] && missing.extra.isEmpty)

        let extra = CheckResult(edges: 1...300, stored: [second, first], found: [first])
        #expect(!extra.isMatch && extra.missing.isEmpty && extra.extra == [second])

        let both = CheckResult(edges: 1...300, stored: [first], found: [second])
        #expect(both.missing == [second] && both.extra == [first])
    }
}

/// Gespeicherte Prüfdaten einschließlich der separat abgelegten Abweichungen.
private struct CheckRecord {
    let id: Int64
    let edges: ClosedRange<Edge>
    let result: String
    let stored: Int
    let missingCount: Int
    let extraCount: Int
    var missing: [Brick] = []
    var extra: [Brick] = []
}

/// Liest Prüfläufe unabhängig vom produktiven Speicherzugriff.
/// - Parameters:
///   - url: Bestehende Testdatenbank.
///   - series: Name der geprüften Reihe.
/// - Returns: Ein Eintrag je Prüfung in Ablagereihenfolge.
/// - Throws: Bei SQLite-Fehlern oder ungültigen Ziegeln.
private func storedChecks(_ url: URL, series: String) throws -> [CheckRecord] {
    var db: OpaquePointer?
    defer { sqlite3_close(db) }
    guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
        throw StoreError.inconsistent("Prüfdatenbank nicht lesbar")
    }
    let sql = """
        SELECT c.id, c.start_edge, c.end_edge, c.result, c.stored, c.missing, c.extra,
               d.kind, d.a, d.b, d.c
        FROM checks c JOIN series s ON s.id = c.series_id
        LEFT JOIN check_differences d ON d.check_id = c.id
        WHERE s.path || ' ' || s.options || ' ab ' || s.lower_edge = ? ORDER BY c.id, d.a, d.b, d.c
        """
    var statement: OpaquePointer?
    defer { sqlite3_finalize(statement) }
    guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK,
          sqlite3_bind_text(statement, 1, series, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self)) == SQLITE_OK else {
        throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
    }
    func number(_ column: Int32) -> Int { Int(sqlite3_column_int64(statement, column)) }
    var records: [CheckRecord] = []
    while true {
        switch sqlite3_step(statement) {
        case SQLITE_DONE:
            return records
        case SQLITE_ROW:
            let id = sqlite3_column_int64(statement, 0)
            if records.last?.id != id {
                records.append(CheckRecord(id: id, edges: number(1)...number(2),
                                           result: String(cString: sqlite3_column_text(statement, 3)),
                                           stored: number(4), missingCount: number(5), extraCount: number(6)))
            }
            guard let kind = sqlite3_column_text(statement, 7) else { continue }
            let difference = try brick(number(8), number(9), number(10))
            switch String(cString: kind) {
            case "missing": records[records.count - 1].missing.append(difference)
            case "extra": records[records.count - 1].extra.append(difference)
            default: throw StoreError.inconsistent("Unbekannte Abweichung")
            }
        default:
            throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
        }
    }
}

@Suite("Prüfläufe gegen den Bestand", .timeLimit(.minutes(1)))
struct StoredCheckTests {
    /// Legt Euklid-Seitenpaare bis `upper` mit Paketgröße 100 ab; der Lauf ergibt einen Bereich.
    private func storeEuclid(_ url: URL, to upper: Edge) async throws -> String {
        let configuration = try EulerCore.Configuration(from: 1, to: upper, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        return configuration.contract.series
    }

    /// Führt einen Prüflauf aus und liefert seine Ergebnisse.
    private func check(_ url: URL, _ reference: String, _ checker: EulerCore.Configuration,
                       within: [ClosedRange<Edge>]? = nil) async throws -> [CheckResult] {
        var results: [CheckResult] = []
        let stored = try StoredCheck(store: SQLiteStore(url: url), reference: reference, checker: checker, within: within)
        try await stored.run(profileName: "Prüfung", addOns: .init()) { results.append($0) }
        return results
    }

    @Test("Schreibfehler beim Sichern in der Pause beendet die Prüfung als fehlgeschlagen")
    func pauseWriteFailure() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 500)
        let store = try SQLiteStore(url: url)
        let config = try EulerCore.Configuration(from: 1, to: 500, workers: 1, rangeSize: 25)
        let plan = try StoredCheck(store: store, reference: series, checker: config)
        try manipulate(url, """
            CREATE TRIGGER reject_check BEFORE INSERT ON checks BEGIN SELECT RAISE(ABORT, 'Prüffehler'); END;
            """)
        let control = EulerCore.RunControl()
        await #expect(throws: StoreError.self) {
            try await plan.run(profileName: "Pause", addOns: .init(), control: control, onBatch: { batch in
                if batch.edges.upperBound == 100 { control.pause() }
            }) { _ in }
        }
        #expect(control.state == .ended)
        #expect(try store.runs().last?.status == .failed)
        #expect(try storedChecks(url, series: series).isEmpty)
    }

    @Test("Prüfpakete folgen der Paketgröße des Prüfers, unabhängig von den abgelegten Bereichen",
          arguments: [1, 4])
    func batchesWithinStoredRanges(workers: Int) async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let stored = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 500)
        try await StoredSearch(url: url, configuration: stored).run(profileName: "Bestand", addOns: .init()) { _ in }
        let series = stored.contract.series
        try manipulate(url, "DELETE FROM findings WHERE a = 240")

        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, workers: workers, rangeSize: 30)
        let check = try StoredCheck(store: SQLiteStore(url: url), reference: series, checker: gauss)
        #expect(check.ranges == [1...1_000] && check.packageCount == 34)
        #expect(check.configuration?.rangeSize == 30 && check.configuration?.workers == workers)
        var results: [CheckResult] = []
        try await check.run(profileName: "Prüfung", addOns: .init()) { results.append($0) }
        results.sort { $0.edges.lowerBound < $1.edges.lowerBound }
        #expect(results.map(\.edges) == (0..<34).map { $0 * 30 + 1...min(1_000, $0 * 30 + 30) })
        let mismatches = results.filter { !$0.isMatch }
        #expect(mismatches.map(\.edges) == [211...240])
        #expect(mismatches.first?.missing == [try brick(240, 117, 44)] && mismatches.first?.extra.isEmpty == true)
        #expect(results.map(\.stored).reduce(0, +) == 4)
        // Abgelegt wird je zusammenhängendem bestandenen Bereich eine Zeile, die Abweichung einzeln.
        #expect(try storedChecks(url, series: series).map(\.edges).sorted { $0.lowerBound < $1.lowerBound }
                == [1...210, 211...240, 241...1_000])
        let run = try #require(try SQLiteStore(url: url).runs().first { $0.checkedSeries == series })
        #expect(run.execution?.rangeSize == 30 && run.execution?.selection == [1...1_000])
    }

    @Test("Fortsetzung schneidet neue Prüfpakete an alten Prüfgrenzen ab")
    func resumeOnGrid() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 250)
        let first = try EulerCore.Configuration(from: 1, to: 250, algorithm: .gaussian, rangeSize: 75)
        _ = try await check(url, series, first, within: [1...75])
        let next = try EulerCore.Configuration(from: 1, to: 250, algorithm: .gaussian, rangeSize: 100)
        let plan = try StoredCheck(store: SQLiteStore(url: url), reference: series, checker: next)
        #expect(plan.packageCount == 3)
        #expect(try await check(url, series, next).map(\.edges) == [76...100, 101...200, 201...250])
        #expect(try storedChecks(url, series: series).map(\.edges) == [1...75, 76...250])
    }

    @Test("Die Einschränkung schneidet die abgelegten Bereiche zu")
    func restricted() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let stored = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 500)
        try await StoredSearch(url: url, configuration: stored).run(profileName: "Bestand", addOns: .init()) { _ in }
        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian)
        let check = try StoredCheck(store: SQLiteStore(url: url), reference: stored.contract.series,
                                    checker: gauss, within: [1...700])
        #expect(check.ranges == [1...700] && check.edgeCount == 700)
        let outside = try StoredCheck(store: SQLiteStore(url: url), reference: stored.contract.series,
                                      checker: gauss, within: [2_000...3_000])
        #expect(outside.configuration == nil && outside.ranges.isEmpty)
    }

    @Test("Unabhängige Verfahren bestätigen den Bestand; bestandene Kanten werden nicht erneut geprüft")
    func matches() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)

        let direct = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .bruteForce, mode: .direct, rangeSize: 100)
        let directChecks = try await check(url, "1", direct, within: [1...700])
        #expect(directChecks.map(\.edges) == (0..<7).map { $0 * 100 + 1...$0 * 100 + 100 })
        #expect(directChecks.allSatisfy { $0.isMatch })
        let partial = try #require(try SQLiteStore(url: url).series().first)
        #expect(partial.uncheckedEdges == 300 && partial.checkedEdges == 700)
        #expect(partial.checkRuns == 1 && partial.checksPerEdge == 0...1)
        // Bestandene Pakete eines Laufs bilden eine Prüfzeile, unabhängig von der Paketgröße.
        #expect(try storedChecks(url, series: series).map(\.edges) == [1...700])

        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, mode: .sidePairs, rangeSize: 100)
        let gaussChecks = try await check(url, series, gauss)
        #expect(gaussChecks.count == 10 && gaussChecks.allSatisfy { $0.isMatch })
        #expect(gaussChecks.map(\.stored).reduce(0, +) == 5)

        // Dasselbe Verfahren prüft nichts erneut; das andere nur die restlichen Kanten.
        #expect(try StoredCheck(store: SQLiteStore(url: url), reference: series, checker: gauss).configuration == nil)
        #expect(try await check(url, series, direct, within: [1...1_000]).map(\.edges) == [701...800, 801...900, 901...1_000])

        // Erweiterter Bestand: nur die neuen Bereiche.
        _ = try await storeEuclid(url, to: 1_500)
        #expect(try await check(url, series, gauss).map(\.edges.lowerBound) == [1_001, 1_101, 1_201, 1_301, 1_401])

        let store = try SQLiteStore(url: url)
        let runs = try store.runs()
        #expect(runs.filter { $0.checkedSeries == series }.count == 4)
        #expect(runs.allSatisfy { $0.status == .finished })
        #expect(try store.series().first?.checkedEdges == 1_500)
        #expect(try storedChecks(url, series: series).map(\.edges) == [1...700, 1...1_000, 701...1_000, 1_001...1_500])
    }

    @Test("Vollständigkeitskarte zeigt Lücken und ungeprüfte Bereiche bis zur größten Kante")
    func coverageMap() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        _ = try await storeEuclid(url, to: 300)
        try manipulate(url, "INSERT INTO ranges (series_id, start_edge, end_edge, run_id, seconds) SELECT series_id, 401, 500, run_id, NULL FROM ranges LIMIT 1")
        let store = try SQLiteStore(url: url)
        let series = try #require(try store.series().first)
        let map = try store.coverageMap(series: series)
        #expect(map == [.init(edges: 1...300, state: .unchecked), .init(edges: 301...400, state: .gap),
                        .init(edges: 401...500, state: .unchecked)])
        // Die Karte deckt dieselben Kanten ab wie Tabelle und Lückenliste.
        #expect(map.filter { $0.state == .gap }.map(\.edges) == (try store.gaps(series: series)))
        #expect(map.filter { $0.state != .gap }.reduce(0) { $0 + $1.edges.count } == series.edges)
    }

    @Test("Jüngste Prüfung je Prüfer entscheidet, Abweichungen bleiben sichtbar")
    func latestCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let name = try await storeEuclid(url, to: 300)
        let store = try SQLiteStore(url: url)
        let euclid = try EulerCore.Configuration(from: 1, to: 300, algorithm: .euclid, rangeSize: 100)
        let gauss = try EulerCore.Configuration(from: 1, to: 300, algorithm: .gaussian, rangeSize: 100)
        _ = try await check(url, name, euclid)
        #expect(try store.series().first?.selfCheckedEdges == 300)
        #expect(try store.coverageMap(series: #require(store.series().first)) == [.init(edges: 1...300, state: .selfChecked)])
        _ = try await check(url, name, gauss)
        #expect(try store.series().first?.independentEdges == 300)
        try manipulate(url, "DELETE FROM findings WHERE a = 240")
        let repeatPlan = try StoredCheck(store: store, reference: name, checker: gauss, recheck: true)
        try await repeatPlan.run(profileName: "Wiederholung", addOns: .init()) { _ in }
        let row = try #require(try store.series().first)
        #expect(row.checkedEdges == 200 && row.mismatchedEdges == 100)
        #expect(try store.coverageMap(series: row) == [.init(edges: 1...200, state: .independent),
                                                       .init(edges: 201...300, state: .mismatched)])
        #expect(row.uncheckedEdges == 0 && row.checkRuns == 3)
        #expect(row.checksPerEdge == 3...3)
        #expect(try store.uncheckedRanges(series: name, checker: gauss.contract) == [201...300])
        #expect(try store.uncheckedRanges(series: name, checker: euclid.contract).isEmpty)
        try manipulate(url, "INSERT INTO findings SELECT id, 240, 117, 44 FROM series")
        #expect(try await check(url, name, gauss).map(\.edges) == [201...300])
        #expect(try store.series().first?.independentEdges == 300)
        // Je Lauf eine Zeile, nur die Wiederholung teilt sich in Bestanden und Abweichung.
        #expect(try storedInt(url, "SELECT COUNT(*) FROM checks") == 5)
        let corrected = try #require(try store.series().first)
        #expect(corrected.checkRuns == 4 && corrected.checksPerEdge == 3...4)
        #expect(corrected.uncheckedEdges == 0 && corrected.mismatchedEdges == 0)
    }

    @Test("Brute Force direkt ohne Vorfilter siegelt als Referenz, mit Filter oder als eigener Weg nicht")
    func referenceCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let name = try await storeEuclid(url, to: 300)
        let store = try SQLiteStore(url: url)
        let filtered = try EulerCore.Configuration(from: 1, to: 300, algorithm: .bruteForce, mode: .direct,
                                                   options: ["parity": "on"], rangeSize: 100)
        _ = try await check(url, name, filtered)
        #expect(try store.series().first?.independentEdges == 300)
        let reference = try EulerCore.Configuration(from: 1, to: 300, algorithm: .bruteForce, mode: .direct, rangeSize: 100)
        _ = try await check(url, name, reference, within: [1...200])
        let row = try #require(try store.series().first)
        #expect(row.referenceEdges == 200 && row.independentEdges == 100 && row.checkedEdges == 300)
        #expect(try store.coverageMap(series: row) == [.init(edges: 1...200, state: .reference),
                                                       .init(edges: 201...300, state: .independent)])

        // Eine Reihe des Referenzwegs prüft sich mit ihm nur selbst.
        let own = try EulerCore.Configuration(from: 1, to: 100, algorithm: .bruteForce, mode: .direct, rangeSize: 100)
        try await StoredSearch(url: url, configuration: own).run(profileName: "Referenzreihe", addOns: .init()) { _ in }
        _ = try await check(url, own.contract.series, own)
        let referenceSeries = try #require(try store.series().first { $0.name == own.contract.series })
        #expect(referenceSeries.selfCheckedEdges == 100 && referenceSeries.referenceEdges == 0)
    }

    @Test("Fehlender Fund im Bestand wird als Abweichung mit dem Ziegel abgelegt")
    func mismatch() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)
        try manipulate(url, "DELETE FROM findings WHERE a = 240")

        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, mode: .direct, rangeSize: 100)
        let results = try await check(url, series, gauss)
        let expected = try brick(240, 117, 44)
        #expect(results.filter { !$0.isMatch }.map(\.edges) == [201...300])
        #expect(results.first { !$0.isMatch }?.missing == [expected])

        // Bestandene Pakete bilden je zusammenhängendem Bereich eine Zeile, die Abweichung bleibt einzeln.
        let stored = try storedChecks(url, series: series).sorted { $0.edges.lowerBound < $1.edges.lowerBound }
        #expect(stored.map(\.edges) == [1...200, 201...300, 301...1_000])
        #expect(stored.map(\.stored).reduce(0, +) == results.map(\.stored).reduce(0, +))
        let row = try #require(stored.first { $0.result == "mismatch" })
        let result = try #require(results.first { !$0.isMatch })
        #expect(row.edges == result.edges && row.stored == result.stored)
        #expect(row.missingCount == result.missing.count && row.missing == result.missing)
        #expect(row.extraCount == result.extra.count && row.extra == result.extra)
        // Das abweichende Prüfpaket bleibt ungeprüft und wird beim nächsten Lauf erneut verglichen.
        #expect(try await check(url, series, gauss).map(\.edges) == [201...300])
    }

    @Test("Fehlende und überzählige Ziegel bleiben derselben Prüfung zugeordnet")
    func mixedDifferences() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 300)
        try manipulate(url, "DELETE FROM findings WHERE a = 275")
        let store = try SQLiteStore(url: url)
        let checker = try EulerCore.Configuration(from: 1, to: 300, algorithm: .gaussian)
        let run = RunRecord(profileName: "Prüfung", contract: checker.contract, checkedSeries: series)
        let extra = try brick(240, 117, 44)
        let missing = try brick(275, 252, 240)
        try store.begin(run)
        try store.record(CheckResult(edges: 201...300, stored: [extra], found: [missing]), run: run.id, elapsed: .zero)
        try store.finish(run: run.id, seconds: 0, status: .finished)

        let rows = try storedChecks(url, series: series)
        #expect(rows.count == 1)
        let row = try #require(rows.first)
        #expect(row.result == "mismatch" && row.stored == 1)
        #expect(row.missingCount == 1 && row.missing == [missing])
        #expect(row.extraCount == 1 && row.extra == [extra])
    }

    @Test("Prüfung derselben Reihe wird gekennzeichnet")
    func selfCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 300)
        let same = try StoredCheck(store: SQLiteStore(url: url), reference: series,
                                   checker: EulerCore.Configuration(from: 1, to: 300, algorithm: .euclid))
        #expect(same.isSelfCheck && same.ranges == [1...300])
        let other = try StoredCheck(store: SQLiteStore(url: url), reference: series,
                                    checker: EulerCore.Configuration(from: 1, to: 300, algorithm: .gaussian))
        #expect(!other.isSelfCheck)
    }

    @Test("Unbekannte Reihe, abweichende Untergrenze und Prüfung außerhalb der Abdeckung werden abgelehnt")
    func rejects() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 300)
        let store = try SQLiteStore(url: url)
        let checker = try EulerCore.Configuration(from: 1, to: 300, algorithm: .gaussian)
        #expect(throws: StoreError.self) { try StoredCheck(store: store, reference: "2", checker: checker) }
        #expect(throws: StoreError.self) { try StoredCheck(store: store, reference: "unbekannt", checker: checker) }
        #expect(throws: StoreError.self) {
            try StoredCheck(store: store, reference: series, checker: EulerCore.Configuration(from: 2, to: 300, algorithm: .gaussian))
        }
        let run = RunRecord(profileName: "Prüfung", contract: checker.contract, checkedSeries: series)
        try store.begin(run)
        #expect(throws: StoreError.self) {
            try store.record(CheckResult(edges: 251...350, stored: [], found: []), run: run.id, elapsed: .zero)
        }
        #expect(throws: StoreError.self) {
            try store.begin(RunRecord(profileName: "x", contract: checker.contract, checkedSeries: "unbekannt"))
        }
    }

    @Test("Abbruch: Lauf cancelled, geprüfte Pakete bleiben, Fortsetzung prüft den Rest")
    func cancellation() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)
        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, workers: 1, rangeSize: 100)
        let stored = try StoredCheck(store: SQLiteStore(url: url), reference: series, checker: gauss)
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await stored.run(profileName: "Abbruch", addOns: .init()) { _ in
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let store = try SQLiteStore(url: url)
        #expect(try store.runs().last?.status == .cancelled)
        #expect(try storedChecks(url, series: series).map(\.edges) == [1...300])
        #expect(try await check(url, series, gauss).count == 7)
    }

    @Test("--recheck wiederholt eine bestandene Selbstprüfung mit eigenen Laufparametern")
    func recheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 500)
        let store = try SQLiteStore(url: url)
        var runs: [RunRecord] = []
        for workers in [1, 2] {
            let checker = try EulerCore.Configuration(from: 1, to: 500, algorithm: .euclid, workers: workers)
            if workers == 2 {
                // Ohne --recheck rechnet die zweite Messung nichts.
                #expect(try StoredCheck(store: store, reference: series, checker: checker).configuration == nil)
            }
            let stored = try StoredCheck(store: store, reference: series, checker: checker, recheck: true)
            #expect(stored.ranges == [1...500] && stored.isSelfCheck)
            runs.append(try #require(try await stored.run(profileName: "Messung", addOns: .init()) { #expect($0.isMatch) }))
        }
        #expect(runs.map { $0.execution?.workers } == [1, 2])
        // Die Paketgröße ist die des Prüfers (Standard), nicht die des Bestands: ein Prüfpaket je Lauf.
        #expect(runs.map { $0.execution?.rangeSize } == [EulerCore.Configuration.defaultRangeSize, EulerCore.Configuration.defaultRangeSize])
        #expect(try runs.map { try store.rangeTimes(run: $0.id)?.count } == [1, 1])
    }

    @Test("CLI: --check mit id oder Name, --series; Obergrenze nur ausdrücklich")
    func cli() throws {
        let check = try CLIOptions.parse(["--check", "1", "--algo", "gaussian"])
        #expect(check.checkSeries == "1" && check.usesStore && check.storePath == nil && !check.hasExplicitRange)
        let named = try CLIOptions.parse(["--check", "euclid/side-pairs generator=mn ab 1", "--store", "/tmp/x.sqlite", "--ranges", "1-700"])
        #expect(named.checkSeries == "euclid/side-pairs generator=mn ab 1" && named.storePath == "/tmp/x.sqlite" && named.hasExplicitRange)
        let list = try CLIOptions.parse(["--series"])
        #expect(list.listSeries && list.usesStore)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--check", "1", "--series"]) }
        #expect(try CLIOptions.parse(["--check", "1", "--ranges", "1-10"]).hasExplicitRange)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--check"]) }
        #expect(try CLIOptions.parse(["--check", "1", "--recheck"]).recheck)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--recheck"]) }
    }

    @Test("CLI: --external braucht --list und --source, --as-of ist optional")
    func cliExternal() throws {
        let external = try CLIOptions.parse(["--external", "1", "--list", "liste.txt", "--source", "OEIS", "--store", "/tmp/x.sqlite"])
        #expect(external.external == .init(series: "1", listPath: "liste.txt", source: "OEIS", asOf: nil) && external.usesStore)
        #expect(try CLIOptions.parse(["--external", "1", "--list", "l", "--source", "s", "--as-of", "2026-12-01"]).external?.asOf == "2026-12-01")
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--external", "1", "--list", "l"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--list", "l", "--source", "s"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--external", "1", "--list", "l", "--source", "s", "--series"]) }
    }

    @Test("Externer Abgleich: Siegel „extern“, jüngster Abgleich je Quelle, nicht abgedeckte Teile benannt")
    func externalCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let name = try await storeEuclid(url, to: 1_000)
        let store = try SQLiteStore(url: url)
        let series = try #require(try store.series().first)
        let list = try store.bricks(series: name)
        let result = try store.compareExternal(series: series, list: list, edges: 1...1_200, source: "Liste A", asOf: "2026-12-26")
        #expect(result.checks.map(\.edges) == [1...1_000] && result.checks.allSatisfy(\.isMatch))
        #expect(result.checks.first?.listed == list.count && result.uncovered == [1_001...1_200])
        let matched = try #require(try store.series().first)
        #expect(matched.externalEdges == 1_000 && matched.checkedEdges == 1_000 && matched.checksPerEdge == 0...0)
        #expect(try store.coverageMap(series: matched) == [.init(edges: 1...1_000, state: .external)])

        // Ein fehlender Ziegel in der Liste: Der jüngste Abgleich dieser Quelle weicht ab.
        let shortened = list.filter { $0.a != 240 }
        let missing = try store.compareExternal(series: series, list: shortened, edges: 1...1_000, source: "Liste A", asOf: "2026-12-27")
        #expect(missing.checks.first?.extra.map(\.a) == [240] && missing.checks.first?.isMatch == false)
        #expect(try store.series().first?.mismatchedEdges == 1_000)
        // Eine zweite, vollständige Quelle ändert nichts an der Abweichung der ersten.
        _ = try store.compareExternal(series: series, list: list, edges: 1...1_000, source: "Liste B", asOf: "2026-12-27")
        #expect(try store.series().first?.mismatchedEdges == 1_000)
        _ = try store.compareExternal(series: series, list: list, edges: 1...1_000, source: "Liste A", asOf: "2026-12-28")
        #expect(try store.series().first?.externalEdges == 1_000)
        #expect(try storedInt(url, "SELECT COUNT(*) FROM external_checks") == 4)
    }

    @Test("Ziegelliste: Trennzeichen, Kommentare, Reihenfolge, Vielfache und Fehlerzeile")
    func brickList() throws {
        let text = """
            # Quelle: Beispiel
            240 117 44
            44,117,240   # doppelt, andere Reihenfolge
            275\t252\t240

            480; 234; 88
            """
        let parsed = try BrickList.parse(text)
        #expect(parsed.bricks.map(\.a) == [240, 275] && parsed.nonPrimitive == 1)
        #expect(throws: BrickList.ParseError(line: 2, text: "240 117 45")) { try BrickList.parse("# x\n240 117 45") }
        let formatted = BrickList.format(parsed.bricks, header: ["Bereich 1-300"])
        #expect(formatted == "# Bereich 1-300\n240 117 44\n275 252 240\n")
        #expect(try BrickList.parse(formatted).bricks == parsed.bricks)
    }
}
