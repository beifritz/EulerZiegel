import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("GUI-Ergebnisablage")
@MainActor
struct StoreViewModelTests {
    @Test("Reihen teilen sich Ziegel und zählen bestätigte Bereiche je Reihe")
    func bricksAndStatistics() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let model = StoreViewModel()
        let euclid = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 500)
        let direct = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .bruteForce, mode: .direct)
        for configuration in [euclid, direct] {
            let search = try StoredSearch(url: url, configuration: configuration)
            _ = try await search.run(profileName: "Suche", addOns: .init()) { _ in }
        }
        try await model.open(url: url)
        let rows = try await model.bricks(series: euclid.contract.series)
        let otherRows = try await model.bricks(series: direct.contract.series)
        #expect(rows == otherRows && rows.count == 5)
        #expect(model.series.count == 2 && model.brickCount == 5)
        #expect(model.checkRunCount == 0 && model.checkedRangeCount == 0)

        let check = try StoredCheck(store: BrickStoreSQLite(url: url), reference: euclid.contract.series,
                                    checker: direct, within: nil)
        _ = try await check.run(profileName: "Prüfung", addOns: .init()) { _ in }
        try await model.reload()
        #expect(model.runs.count == 3 && model.checkRunCount == 1)
        #expect(model.checkedRangeCount == 2 && model.brickCount == 5)
    }

    @Test("Öffnen auf Anfrage, Neuladen und Wechsel zu einer leeren Ablage")
    func loadSeries() async throws {
        let url = temporaryStoreURL()
        let other = temporaryStoreURL()
        defer {
            removeStore(url)
            removeStore(other)
        }
        let model = StoreViewModel()
        try await model.reload()
        #expect(model.store == nil)
        let writer = try BrickStoreSQLite(url: url)
        try await model.open(url: url)
        #expect(model.storeURL == url)
        #expect(model.series.isEmpty && model.runs.isEmpty)

        let configuration = try BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 500)
        let search = try StoredSearch(url: url, configuration: configuration)
        _ = try await search.run(profileName: "GUI", addOns: .init()) { _ in }
        try writer.begin(BrickSearchRun(profileName: "Fortsetzung", contract: configuration.contract))
        try await model.reload()
        #expect(model.runs.first?.profileName == "Fortsetzung")
        #expect(model.series == (try writer.series()))
        #expect(model.runs == Array(try writer.runs().reversed()))
        let row = try #require(model.series.first)
        #expect(row.ranges == 2 && row.upperEdge == 1_000)
        #expect(row.bricks == 5 && row.checkedRanges == 0)

        _ = try BrickStoreSQLite(url: other)
        try await model.open(url: other)
        #expect(model.storeURL == other)
        #expect(model.series.isEmpty && model.runs.isEmpty)
    }

    @Test("Fehler beim Öffnen erhält den Bestand und lässt einen neuen Versuch zu")
    func invalidDatabase() async throws {
        let url = temporaryStoreURL()
        let invalid = temporaryStoreURL()
        defer {
            removeStore(url)
            removeStore(invalid)
        }
        let model = StoreViewModel()
        let writer = try BrickStoreSQLite(url: url)
        let contract = try BrickSearchConfiguration(from: 1, to: 1_000).contract
        try writer.begin(BrickSearchRun(profileName: "Leer", contract: contract))
        try await model.open(url: url)
        let original = model.store
        #expect(try #require(model.series.first).upperEdge == nil)
        try Data("Keine SQLite-Datei".utf8).write(to: invalid)
        await #expect(throws: (any Error).self) { try await model.open(url: invalid) }
        #expect(model.store === original)
        #expect(model.series.count == 1 && model.runs.count == 1)
        #expect(model.errorMessage != nil && !model.isLoading)
        try await model.reload()
        #expect(model.errorMessage == nil)
    }
}
