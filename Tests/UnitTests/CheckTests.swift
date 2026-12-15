import Foundation
import Testing
@testable import EulerZiegelCore

/// Kurzform für einen bekannten Ziegel.
private func brick(_ a: Edge, _ b: Edge, _ c: Edge) throws -> Brick {
    try #require(Brick(a: a, b: b, c: c))
}

@Suite("Prüfergebnis je Bereich")
struct BrickSearchCheckTests {
    @Test("Übereinstimmung, fehlende und überzählige Ziegel; Reihenfolge und Skalierungen ohne Einfluss")
    func compare() throws {
        let first = try brick(240, 117, 44)
        let second = try brick(275, 252, 240)
        let scaled = try brick(480, 234, 88)
        let match = BrickSearchCheck(edges: 1...300, stored: [first, second], found: [second, scaled, first])
        #expect(match.isMatch && match.stored == 2)

        let missing = BrickSearchCheck(edges: 1...300, stored: [first], found: [second, first])
        #expect(!missing.isMatch && missing.missing == [second] && missing.extra.isEmpty)

        let extra = BrickSearchCheck(edges: 1...300, stored: [second, first], found: [first])
        #expect(!extra.isMatch && extra.missing.isEmpty && extra.extra == [second])

        let both = BrickSearchCheck(edges: 1...300, stored: [first], found: [second])
        #expect(both.missing == [second] && both.extra == [first])
    }
}

@Suite("Prüfläufe gegen den Bestand")
struct StoredCheckTests {
    /// Legt Euklid-Seitenpaare bis `upper` in Bereichen zu 100 ab.
    private func storeEuclid(_ url: URL, to upper: Edge) async throws -> String {
        let configuration = try BrickSearchConfiguration(from: 1, to: upper, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Bestand", addOns: .init()) { _ in }
        return configuration.contract.series
    }

    /// Führt einen Prüflauf aus und liefert seine Ergebnisse.
    private func check(_ url: URL, _ reference: String, _ checker: BrickSearchConfiguration,
                       within: [ClosedRange<Edge>]? = nil) async throws -> [BrickSearchCheck] {
        var results: [BrickSearchCheck] = []
        let stored = try StoredCheck(store: BrickStoreSQLite(url: url), reference: reference, checker: checker, within: within)
        try await stored.run(profileName: "Prüfung", addOns: .init()) { results.append($0) }
        return results
    }

    @Test("Unabhängige Verfahren bestätigen den Bestand; bestandene Bereiche werden nicht erneut geprüft")
    func matches() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)

        let direct = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .bruteForce, mode: .direct)
        let directChecks = try await check(url, "1", direct, within: [1...700])
        #expect(directChecks.map(\.edges) == (0..<7).map { $0 * 100 + 1...$0 * 100 + 100 })
        #expect(directChecks.allSatisfy { $0.isMatch })

        let gauss = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .gaussian, mode: .sidePairs)
        let gaussChecks = try await check(url, series, gauss)
        #expect(gaussChecks.count == 10 && gaussChecks.allSatisfy { $0.isMatch })
        #expect(gaussChecks.map(\.stored).reduce(0, +) == 5)

        // Dasselbe Verfahren prüft nichts erneut; das andere nur die restlichen Bereiche.
        #expect(try StoredCheck(store: BrickStoreSQLite(url: url), reference: series, checker: gauss).configuration == nil)
        #expect(try await check(url, series, direct, within: [1...1_000]).map(\.edges) == [701...800, 801...900, 901...1_000])

        // Erweiterter Bestand: nur die neuen Bereiche.
        _ = try await storeEuclid(url, to: 1_500)
        #expect(try await check(url, series, gauss).map(\.edges.lowerBound) == [1_001, 1_101, 1_201, 1_301, 1_401])

        let store = try BrickStoreSQLite(url: url)
        let runs = try store.runs()
        #expect(runs.filter { $0.checkedSeries == series }.count == 4)
        #expect(runs.allSatisfy { $0.status == .finished })
        #expect(try store.series().first?.checkedRanges == 15)
        #expect(try store.checks(series: series).count == 25)
    }

    @Test("Fehlender Fund im Bestand wird als Abweichung mit dem Ziegel abgelegt")
    func mismatch() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)
        try manipulate(url, "DELETE FROM findings WHERE a = 240")

        let gauss = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .gaussian, mode: .direct)
        let results = try await check(url, series, gauss)
        let expected = try brick(240, 117, 44)
        #expect(results.filter { !$0.isMatch }.map(\.edges) == [201...300])
        #expect(results.first { !$0.isMatch }?.missing == [expected])

        let stored = try BrickStoreSQLite(url: url).checks(series: series)
        #expect(stored.map(\.check) == results)
        // Der abweichende Bereich bleibt ungeprüft und wird beim nächsten Lauf erneut verglichen.
        #expect(try await check(url, series, gauss).map(\.edges) == [201...300])
    }

    @Test("Prüfung derselben Reihe wird gekennzeichnet")
    func selfCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 300)
        let same = try StoredCheck(store: BrickStoreSQLite(url: url), reference: series,
                                   checker: BrickSearchConfiguration(from: 1, to: 300, algorithm: .euclid))
        #expect(same.isSelfCheck && same.ranges.count == 3)
        let other = try StoredCheck(store: BrickStoreSQLite(url: url), reference: series,
                                    checker: BrickSearchConfiguration(from: 1, to: 300, algorithm: .gaussian))
        #expect(!other.isSelfCheck)
    }

    @Test("Unbekannte Reihe, abweichende Untergrenze und fremder Prüfbereich werden abgelehnt")
    func rejects() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 300)
        let store = try BrickStoreSQLite(url: url)
        let checker = try BrickSearchConfiguration(from: 1, to: 300, algorithm: .gaussian)
        #expect(throws: BrickSearchStoreError.self) { try StoredCheck(store: store, reference: "2", checker: checker) }
        #expect(throws: BrickSearchStoreError.self) { try StoredCheck(store: store, reference: "unbekannt", checker: checker) }
        #expect(throws: BrickSearchStoreError.self) {
            try StoredCheck(store: store, reference: series, checker: BrickSearchConfiguration(from: 2, to: 300, algorithm: .gaussian))
        }
        let run = BrickSearchRun(profileName: "Prüfung", contract: checker.contract, checkedSeries: series)
        try store.begin(run)
        #expect(throws: BrickSearchStoreError.self) {
            try store.record(BrickSearchCheck(edges: 1...150, stored: [], found: []), run: run.id)
        }
        #expect(throws: BrickSearchStoreError.self) {
            try store.begin(BrickSearchRun(profileName: "x", contract: checker.contract, checkedSeries: "unbekannt"))
        }
    }

    @Test("Abbruch: Lauf cancelled, geprüfte Bereiche bleiben, Fortsetzung prüft den Rest")
    func cancellation() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let series = try await storeEuclid(url, to: 1_000)
        let gauss = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .gaussian, workers: 1)
        let stored = try StoredCheck(store: BrickStoreSQLite(url: url), reference: series, checker: gauss)
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await stored.run(profileName: "Abbruch", addOns: .init()) { _ in
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let store = try BrickStoreSQLite(url: url)
        #expect(try store.runs().last?.status == .cancelled)
        #expect(try store.checks(series: series).count == 3)
        #expect(try await check(url, series, gauss).count == 7)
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
    }
}
