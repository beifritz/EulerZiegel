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

@Suite("GUI-Scan mit Ergebnisablage")
@MainActor
struct StoredScanTests {
    @Test("Nur fehlende Bereiche werden berechnet und vollständig abgedeckte Läufe entfallen")
    func continuation() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.rangeSize = 250
        model.profile.run.ranges = [.init(start: 1, end: 500)]
        model.scan(store: storage)
        await model.scanTask?.value
        #expect(model.errorMessage == nil)
        #expect(storage.series.first?.ranges == 2)
        #expect(storage.runs.first?.status == .finished)
        let first = model.rows

        model.profile.run.ranges = [.init(start: 1, end: 1_000)]
        model.scan(store: storage)
        await model.scanTask?.value
        #expect(storage.series.first?.ranges == 4)
        #expect(storage.runs.count == 2)
        #expect(model.phaseProgress?.totalRanges == 2)
        #expect(first.count + model.rows.count == 5)
        #expect(model.rows.allSatisfy { $0.a > 500 })
        #expect(storage.brickCount == 5)

        model.scan(store: storage)
        await model.scanTask?.value
        #expect(storage.runs.count == 2)
        #expect(model.rows.isEmpty && model.progress == 1)
        #expect(model.phaseProgress == nil && !storage.isSaving)
        model.scan()
        await model.scanTask?.value
        #expect(model.rows.count == 5 && storage.runs.count == 2)
    }

    @Test("Stop erhält abgeschlossene Bereiche und aktualisiert den Laufstatus")
    func stop() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.workers = 1
        model.profile.run.rangeSize = 500
        model.profile.run.ranges = [.init(start: 1, end: 1_000_000)]
        model.scan(store: storage)
        let task = model.scanTask
        let deadline = ContinuousClock.now + .seconds(5)
        while model.isScanning && model.progress == nil && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        model.stop()
        await task?.value
        #expect(storage.runs.first?.status == .cancelled)
        #expect((storage.series.first?.ranges ?? 0) > 0)
        #expect(storage.brickCount == model.rows.count)
        #expect(!model.isScanning && !storage.isSaving)
    }

    @Test("Prüfung im Scan zählt Bereiche, überspringt bestandene und wiederholt sie mit Recheck")
    func check() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let euclid = try BrickSearchConfiguration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 250)
        _ = try await StoredSearch(url: url, configuration: euclid).run(profileName: "Suche", addOns: .init()) { _ in }
        try manipulate(url, "DELETE FROM findings WHERE a = 240")
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.mode = .check
        model.profile.search = .init(algorithm: .gaussian, mode: .direct)
        model.check(store: storage)
        #expect(model.errorMessage != nil && !model.isScanning)

        model.checkSeries = euclid.contract.series
        model.check(store: storage)
        await model.scanTask?.value
        #expect(model.errorMessage == nil && !model.isSelfCheck)
        #expect(model.checkedCount == 4 && model.matchedCount == 3)
        let mismatch = try #require(model.mismatches.first)
        #expect(model.mismatches.count == 1 && mismatch.check.edges == 1...250)
        #expect(mismatch.check.missing == [try #require(Brick(a: 240, b: 117, c: 44))] && mismatch.check.extra.isEmpty)
        #expect(storage.checkRunCount == 1 && storage.checkedRangeCount == 3 && !storage.isSaving)

        // Ohne Recheck nur der abweichende Bereich, mit Recheck alle Bereiche.
        model.check(store: storage)
        await model.scanTask?.value
        #expect(model.checkedCount == 1 && model.mismatches.count == 1)
        model.recheck = true
        model.checkWithin = [.init(start: 251, end: 1_000)]
        model.check(store: storage)
        await model.scanTask?.value
        #expect(model.checkedCount == 3 && model.matchedCount == 3 && model.mismatches.isEmpty)
        #expect(storage.checkRunCount == 3)
    }

    @Test("Die Ablageoption bleibt außerhalb des Profils")
    func profileSwitch() throws {
        let model = ScanViewModel()
        #expect(!model.storesResults)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        model.storesResults = true
        let data = try RunProfileStore.encode(model.makeProfile())
        #expect(!String(decoding: data, as: UTF8.self).contains("storesResults"))
        try data.write(to: url)
        model.loadProfile(from: url)
        #expect(model.errorMessage == nil && !model.storesResults)
    }
}
