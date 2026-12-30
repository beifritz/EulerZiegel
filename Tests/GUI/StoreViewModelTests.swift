import Foundation
import Observation
import Testing
@testable import EulerZiegelCore

@Suite("GUI-Ergebnisablage", .timeLimit(.minutes(1)))
@MainActor
struct StoreViewModelTests {
    @Test("Offene Kanten eines Laufs: Auswahl ohne die abgedeckten Bereiche der Reihe")
    func openEdges() {
        // Auswahl 1–100 und 201–300, abgedeckt 1–50, 91–210 und 400–500.
        let selection = [1...100, 201...300]
        #expect(StoreViewModel.openEdges(in: selection, covered: []) == 200)
        #expect(StoreViewModel.openEdges(in: selection, covered: [1...50, 91...210, 400...500]) == 40 + 90)
        #expect(StoreViewModel.openEdges(in: selection, covered: [1...300]) == 0)
    }

    @Test("Such- und Prüflauf teilen Profilname, Notiz, Suchweg, Priorität und Add-ons; Worker und Paketgröße nicht")
    func sharedProfile() {
        let scan = ScanViewModel()
        scan.profile.run.workers = 7
        scan.profile.run.rangeSize = 70
        let check = CheckViewModel(scan: scan)
        check.profile.name = "Prüfprofil"
        check.profile.note = "Notiz"
        check.profile.search = .init(algorithm: .euclid, mode: .direct)
        check.profile.run.priority = .alongside
        check.profile.addOns.general.signposts = true
        check.profile.run.workers = 2
        check.profile.run.rangeSize = 20
        #expect(scan.profile.name == "Prüfprofil" && scan.profile.note == "Notiz")
        #expect(scan.profile.search == .init(algorithm: .euclid, mode: .direct))
        #expect(scan.profile.run.priority == .alongside && scan.profile.addOns.general.signposts)
        #expect(scan.profile.run.workers == 7 && scan.profile.run.rangeSize == 70)
        #expect(check.profile.run.workers == 2 && check.profile.run.rangeSize == 20)
        scan.profile.name = "Scan"
        #expect(check.profile.name == "Scan")
    }

    @Test("Stilles Neuladen übernimmt fremde Schreibvorgänge, ohne isLoading und ohne leere Änderungen")
    func quietRefresh() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let model = StoreViewModel()
        try await model.create(url: url)
        let revision = model.revision
        await model.refresh()
        #expect(model.revision == revision && model.runs.isEmpty)

        // Ein zweiter Zugriff schreibt wie die CLI in dieselbe Datei.
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 500)
        _ = try await StoredSearch(url: url, configuration: configuration)
            .run(profileName: "CLI", addOns: .init()) { _ in }
        model.errorMessage = "andere Meldung"
        await model.refresh()
        #expect(model.revision == revision + 1 && !model.isLoading)
        #expect(model.runs.first?.profileName == "CLI" && model.series.count == 1 && model.brickCount == 5)
        #expect(model.errorMessage == "andere Meldung")
        let first = try #require(model.series.first)
        let counts = try #require(try await model.countSeries(series: first))
        #expect(counts.complete == 1_000 && counts.points.last?.count == model.brickCount)

        // Während eines eigenen Laufs liest erst dessen Abschluss neu.
        model.isSaving = true
        try SQLiteStore(url: url).begin(RunRecord(profileName: "Später", contract: configuration.contract))
        await model.refresh()
        #expect(model.runs.count == 1)
        model.isSaving = false
        await model.refresh()
        #expect(model.runs.first?.profileName == "Später")
    }

    @Test("Letzte Datei bleibt nach Schließen und Neustart nur als Angebot erhalten")
    func recentDatabase() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = temporaryStoreURL()
        defer {
            defaults.removePersistentDomain(forName: suite)
            removeStore(url)
        }
        let first = StoreViewModel(defaults: defaults)
        try await first.create(url: url)
        first.close()
        let next = StoreViewModel(defaults: defaults)
        #expect(next.store == nil && next.recentStoreURLs.first == url)
        await next.openRecent(url)
        #expect(next.storeURL == url)
        next.close()
        removeStore(url)
        await next.openRecent(url)
        #expect(next.store == nil && next.errorMessage != nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test("Start öffnet die zuletzt offene Datenbank, nach „Schließen“ keine")
    func launchReopensDatabase() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = temporaryStoreURL()
        defer {
            defaults.removePersistentDomain(forName: suite)
            removeStore(url)
        }
        try await StoreViewModel(defaults: defaults).create(url: url)
        let next = StoreViewModel(defaults: defaults)
        await next.openAtLaunch(environment: [:])
        #expect(next.storeURL == url)
        next.close()
        let closed = StoreViewModel(defaults: defaults)
        await closed.openAtLaunch(environment: [:])
        #expect(closed.store == nil && closed.recentStoreURLs.first == url)
    }

    @Test("Start mit EULERZIEGEL_STORE öffnet diese Datenbank, ohne sie für spätere Starts zu merken")
    func launchUsesEnvironment() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("euler-launch-\(UUID().uuidString)")
        let url = folder.appendingPathComponent("dev.sqlite")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: folder)
        }
        let model = StoreViewModel(defaults: defaults)
        await model.openAtLaunch(environment: [StoreLocation.environmentKey: url.path])
        #expect(model.storeURL == url && FileManager.default.fileExists(atPath: url.path))
        let later = StoreViewModel(defaults: defaults)
        await later.openAtLaunch(environment: [:])
        #expect(later.store == nil)
    }

    @Test("Neu laden und Schließen der Datenbank aus der Umgebung lassen die gewählte Startdatenbank stehen")
    func environmentKeepsChosenDatabase() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let chosen = temporaryStoreURL()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("euler-launch-\(UUID().uuidString)")
        let dev = folder.appendingPathComponent("dev.sqlite")
        defer {
            defaults.removePersistentDomain(forName: suite)
            removeStore(chosen)
            try? FileManager.default.removeItem(at: folder)
        }
        try await StoreViewModel(defaults: defaults).create(url: chosen)
        let model = StoreViewModel(defaults: defaults)
        await model.openAtLaunch(environment: [StoreLocation.environmentKey: dev.path])
        try await model.reload()
        #expect(model.storeURL == dev)
        model.close()
        let later = StoreViewModel(defaults: defaults)
        await later.openAtLaunch(environment: [:])
        #expect(later.storeURL == chosen)
    }

    @Test("Zuletzt geöffnet: neueste zuerst, höchstens fünf")
    func recentList() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let urls = (0..<7).map { _ in temporaryStoreURL() }
        defer {
            defaults.removePersistentDomain(forName: suite)
            urls.forEach(removeStore)
        }
        let model = StoreViewModel(defaults: defaults)
        #expect(model.recentStoreURLs.isEmpty)
        for url in urls { try await model.create(url: url) }
        try await model.open(url: urls[3])
        #expect(model.recentStoreURLs == [urls[3], urls[6], urls[5], urls[4], urls[2]])
        #expect(StoreViewModel(defaults: defaults).recentStoreURLs == model.recentStoreURLs)
        removeStore(urls[6])
        await model.openRecent(urls[6])
        #expect(model.errorMessage != nil && !model.recentStoreURLs.contains(urls[6]))
        #expect(model.storeURL == urls[3])
        model.clearRecentStores()
        #expect(model.recentStoreURLs.isEmpty && StoreViewModel(defaults: defaults).recentStoreURLs.isEmpty)
    }

    @Test("Neue Datenbank schützt vorhandene Dateien und lässt sich wieder öffnen")
    func createAndClose() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let model = StoreViewModel()
        try await model.create(url: url)
        #expect(model.storeURL == url)
        await #expect(throws: (any Error).self) { try await model.create(url: url) }
        #expect(model.storeURL == url)
        model.isSaving = true
        model.close()
        #expect(model.storeURL == url)
        model.isSaving = false
        model.close()
        #expect(model.store == nil && model.errorMessage == nil)
        try await model.open(url: url)
        #expect(model.storeURL == url)
    }

    @Test("Reihen teilen sich Ziegel und zählen bestätigte Kanten je Reihe")
    func bricksAndStatistics() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let model = StoreViewModel()
        let euclid = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 500)
        let direct = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .bruteForce, mode: .direct)
        for configuration in [euclid, direct] {
            let search = try StoredSearch(url: url, configuration: configuration)
            _ = try await search.run(profileName: "Suche", addOns: .init()) { _ in }
        }
        try await model.open(url: url)
        let rows = try await model.bricks(series: euclid.contract.series)
        let otherRows = try await model.bricks(series: direct.contract.series)
        #expect(rows == otherRows && rows.count == 5)
        #expect(model.series.count == 2 && model.brickCount == 5)
        #expect(model.checkRunCount == 0 && model.checkedEdgeCount == 0)
        // Frisch angelegt: Dateigröße bekannt, kein Anlass zum Verkleinern.
        #expect((model.fileSpace?.bytes ?? 0) > 0 && model.fileSpace?.isWorthCompacting == false)

        let check = try StoredCheck(store: SQLiteStore(url: url), reference: euclid.contract.series,
                                    checker: direct, within: nil)
        _ = try await check.run(profileName: "Prüfung", addOns: .init()) { _ in }
        try await model.reload()
        #expect(model.runs.count == 3 && model.checkRunCount == 1)
        #expect(model.checkedEdgeCount == 1_000 && model.brickCount == 5)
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
        let writer = try SQLiteStore(url: url)
        try await model.open(url: url)
        #expect(model.storeURL == url)
        #expect(model.series.isEmpty && model.runs.isEmpty)

        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 500)
        let search = try StoredSearch(url: url, configuration: configuration)
        _ = try await search.run(profileName: "GUI", addOns: .init()) { _ in }
        try writer.begin(RunRecord(profileName: "Fortsetzung", contract: configuration.contract))
        try await model.reload()
        #expect(model.runs.first?.profileName == "Fortsetzung")
        #expect(model.series == (try writer.series()))
        #expect(model.runs == Array(try writer.runs().reversed()))
        let row = try #require(model.series.first)
        #expect(row.ranges == 1 && row.edges == 1_000 && row.upperEdge == 1_000)
        #expect(row.bricks == 5 && row.checkedEdges == 0)
        #expect(row.uncheckedEdges == 1_000 && row.checkRuns == 0 && row.checksPerEdge == 0...0)

        _ = try SQLiteStore(url: other)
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
        let writer = try SQLiteStore(url: url)
        let contract = try EulerCore.Configuration(from: 1, to: 1_000).contract
        try writer.begin(RunRecord(profileName: "Leer", contract: contract))
        try await model.open(url: url)
        let original = model.store
        #expect(try #require(model.series.first).upperEdge == nil)
        try Data("Keine SQLite-Datei".utf8).write(to: invalid)
        await #expect(throws: (any Error).self) { try await model.open(url: invalid) }
        #expect(model.store === original)
        #expect(model.recentStoreURLs.first == url)
        #expect(model.series.count == 1 && model.runs.count == 1)
        #expect(model.errorMessage != nil && !model.isLoading)
        try await model.reload()
        #expect(model.errorMessage == nil)
    }
}

@Suite("Sicherungsstand der Aktivitätsanzeige")
struct SaveStatusTests {
    @Test("Eine Sicherung vor der Meldung „berechnet“ lässt nichts offen")
    func savedBeforeComputed() {
        var status = SaveStatus()
        status.saved([1...100])
        #expect(status.openEdges == 0 && status.lastSaved != nil)
        status.computed(100)
        status.computed(50)
        #expect(status.openEdges == 50)
        status.saved([101...150])
        #expect(status.openEdges == 0)
    }
}

@Suite("GUI-Scan mit Ergebnisablage", .timeLimit(.minutes(1)))
@MainActor
struct StoredScanTests {
    @Test("Fortsetzung behält das Scanraster, die Prüfung plant eigene Pakete")
    func automaticTuning() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.ranges = [.init(start: 1, end: 500)]
        model.automaticTuning = true
        #expect(model.profile.run.rangeSize == 500 && model.profile.run.workers == 1)
        model.scan(store: storage)
        await model.scanTask?.value
        model.profile.run.ranges = [.init(start: 1, end: 800)]
        model.scan(store: storage)
        await model.scanTask?.value
        #expect(storage.runs.first?.execution?.rangeSize == 500)
        #expect(model.profile.run.rangeSize == 500)
        let series = try #require(storage.series.first)
        let checker = CheckViewModel(scan: model)
        checker.automaticTuning = true
        checker.within = [.init(start: 501, end: 800)]
        checker.prepare(series: series, storage: storage)
        await checker.preparation?.value
        #expect(checker.plan?.configuration?.rangeSize == 200)
        #expect(checker.plan?.configuration?.edges.lowerBound == series.lowerEdge)
        #expect(model.profile.run.rangeSize == 500)
        checker.automaticTuning = false
        checker.profile.run.rangeSize = 42
        checker.prepare(series: series, storage: storage)
        await checker.preparation?.value
        #expect(checker.plan?.configuration?.rangeSize == 42)
    }

    @Test("Ein Scan ohne Ablage hält seine Ergebnisse bis Sichern oder Verwerfen")
    func unsavedScan() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        let model = ScanViewModel()
        model.profile.run.rangeSize = 100
        model.profile.run.ranges = [.init(start: 1, end: 500)]
        model.scan()
        await model.scanTask?.value
        #expect(model.hasUnsavedResults && model.held?.edgeCount == 500)
        // Ohne geöffnete Ablage bleibt alles gehalten.
        await model.save(to: storage)
        #expect(model.hasUnsavedResults)

        try await storage.open(url: url)
        model.discardUnsavedResults()
        #expect(!model.hasUnsavedResults)
        await model.save(to: storage)
        #expect(storage.runs.isEmpty)

        model.scan()
        await model.scanTask?.value
        await model.save(to: storage)
        #expect(model.errorMessage == nil && !model.hasUnsavedResults && !storage.isSaving)
        #expect(storage.runs.count == 1 && storage.runs.first?.status == .finished)
        #expect(storage.series.first?.ranges == 1 && storage.brickCount == model.rows.count)

        // Schon vollständig abgelegt: Sichern legt keinen weiteren Lauf an und gibt die Ergebnisse frei.
        model.scan()
        await model.scanTask?.value
        await model.save(to: storage)
        #expect(model.errorMessage == nil && !model.hasUnsavedResults)
        #expect(storage.runs.count == 1)
        #expect(model.resultDescription == "Bereits vollständig gesichert")

        // Erweiterte Auswahl: Nur der fehlende Teil 501…800 kommt als neuer Lauf hinzu.
        model.profile.run.ranges = [.init(start: 1, end: 800)]
        model.scan()
        await model.scanTask?.value
        await model.save(to: storage)
        #expect(storage.runs.count == 2 && storage.series.first?.ranges == 2)
    }

    @Test("Ein ungesicherter Scan lässt sich um weitere Bereiche derselben Reihe erweitern")
    func extendUnsavedScan() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.rangeSize = 100
        model.profile.run.ranges = [.init(start: 1, end: 500)]
        model.scan()
        await model.scanTask?.value
        let first = model.rows.count
        #expect(first > 0)

        model.profile.run.ranges = [.init(start: 1, end: 1_000)]
        model.extend()
        await model.scanTask?.value
        #expect(model.errorMessage == nil && model.held?.edgeCount == 1_000)
        #expect(model.rows.count > first && model.rows.contains { $0.a > 500 })
        #expect(model.resultDescription == "Erweitert um 501–1.000")

        // Nichts Neues in der Auswahl: kein weiterer Lauf.
        model.extend()
        await model.scanTask?.value
        #expect(model.resultDescription == "Auswahl bereits berechnet")

        // Andere minEdge ergibt eine andere Reihe: Erweitern lehnt ab.
        model.profile.search.minEdge = 44
        model.extend()
        #expect(model.errorMessage != nil && !model.isScanning)
        model.profile.search.minEdge = 1

        await model.save(to: storage)
        #expect(storage.runs.count == 1 && storage.series.first?.ranges == 1)
        #expect(storage.brickCount == model.rows.count)
    }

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
        #expect(storage.series.first?.ranges == 1)
        #expect(storage.runs.first?.status == .finished)
        // „gesichert“ kommt über einen eigenen MainActor-Sprung nach dem Lauf an.
        try await settled { model.saveStatus?.lastSaved != nil && model.saveStatus?.openEdges == 0 }
        let first = model.rows

        model.profile.run.ranges = [.init(start: 1, end: 1_000)]
        model.scan(store: storage)
        await model.scanTask?.value
        #expect(storage.series.first?.ranges == 2)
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
        #expect(model.saveStatus == nil)
    }

    /// Wartet kurz auf ausstehende MainActor-Meldungen, etwa „gesichert“ nach dem Lauf.
    private func settled(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while !condition() && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(5)) }
        try #require(condition())
    }

    @Test("Stop beim Neuladen nach dem Commit erhält den erfolgreichen Abschluss")
    func lateStop() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.ranges = [.init(start: 1, end: 500)]
        model.scan(store: storage)
        let task = try #require(model.scanTask)
        withObservationTracking {
            _ = storage.isLoading
        } onChange: {
            MainActor.assumeIsolated { model.stop() }
        }
        await task.value
        #expect(task.isCancelled)
        #expect(storage.runs.first?.status == .finished)
        #expect(model.progress == 1 && model.errorMessage == nil)
        #expect(!model.resultDescription.contains("Abgebrochen"))
        #expect(!model.isScanning && !storage.isSaving)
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
        // `progress` entsteht erst, nachdem ein Bereich in SQLite abgelegt ist. Die Frist
        // schützt nur vor Hängern; unter Last (Gesamtlauf) darf der erste Bereich dauern.
        let deadline = ContinuousClock.now + .seconds(60)
        while model.isScanning && model.progress == nil && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        try #require(model.isScanning && model.progress != nil,
                     "Vor Stop muss mindestens ein Bereich abgelegt und der Scan noch aktiv sein")
        model.stop()
        await task?.value
        #expect(storage.runs.first?.status == .cancelled)
        #expect((storage.series.first?.ranges ?? 0) > 0)
        #expect(storage.brickCount == model.rows.count)
        #expect(!model.isScanning && !storage.isSaving)
    }

    @Test("Fenster teilen den Prüfauftrag und sperren konkurrierende Starts")
    func sharedCheck() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        let scan = ScanViewModel()
        var first = ScanMode.scan
        var second = ScanMode.scan
        first.select(.check, scan: scan, storage: storage)
        #expect(first == .scan)
        for algorithm in [EulerCore.Algorithm.euclid, .gaussian] {
            let config = try EulerCore.Configuration(from: 1, to: 500, algorithm: algorithm, rangeSize: 250)
            try await StoredSearch(url: url, configuration: config).run(profileName: "Test", addOns: .init()) { _ in }
        }
        try await storage.open(url: url)
        first.select(.check, scan: scan, storage: storage)
        let request = try #require(storage.check)
        #expect(request.series == storage.series.first)
        // Such- und Prüflauf teilen den Suchweg; die Bereiche des Scans bleiben.
        let original = scan.profile
        request.viewModel.profile.search = .init(algorithm: .bruteForce, mode: .direct)
        #expect(scan.profile.search == .init(algorithm: .bruteForce, mode: .direct))
        #expect(scan.profile.run == original.run)
        first.select(.scan, scan: scan, storage: storage)
        #expect(first == .scan)
        first.select(.check, scan: scan, storage: storage)
        #expect(storage.check?.viewModel === request.viewModel)

        request.viewModel.prepare(series: request.series, storage: storage)
        await request.viewModel.preparation?.value
        first.start(scan: scan, storage: storage)
        #expect(request.viewModel.isRunning)
        second.start(scan: scan, storage: storage)
        #expect(!scan.isScanning)
        second.select(.check, scan: scan, storage: storage)
        #expect(second == .check)
        second.select(.scan, scan: scan, storage: storage)
        #expect(second == .check)
        let other = try #require(storage.series.last)
        #expect(!storage.selectCheck(other, scan: scan))
        storage.close()
        #expect(storage.store != nil)
        await request.viewModel.task?.value
        #expect(storage.check?.viewModel === request.viewModel)
        #expect(request.viewModel.checkedCount == request.viewModel.total && request.viewModel.total > 0)
        #expect(request.viewModel.plan?.ranges.isEmpty == true)
        first.select(.scan, scan: scan, storage: storage)
        first.start(scan: scan, storage: storage)
        #expect(scan.isScanning)
        request.viewModel.recheck = true
        second.start(scan: scan, storage: storage)
        #expect(!request.viewModel.isRunning)
        await scan.scanTask?.value

        second.select(.check, scan: scan, storage: storage, series: other)
        let replacement = try #require(storage.check)
        #expect(replacement.series == other)
        #expect(replacement.viewModel !== request.viewModel)
        #expect(replacement.viewModel.checkedCount == 0)
        await replacement.viewModel.preparation?.value
        second.start(scan: scan, storage: storage)
        let observer = try #require(storage.check?.viewModel)
        observer.stop()
        await replacement.viewModel.task?.value
        #expect(!observer.isRunning && !storage.isSaving)
        #expect(observer.resultDescription.contains("abgebrochen"))
        let otherURL = temporaryStoreURL()
        defer { removeStore(otherURL) }
        try await storage.create(url: otherURL)
        #expect(storage.check == nil)
        #expect(!storage.selectCheck(scan: scan))
        try await storage.open(url: url)
        #expect(storage.check == nil)
        first.select(.check, scan: scan, storage: storage)
        storage.close()
        #expect(storage.check == nil)
    }

    @Test("Eine Kantenauswahl bleibt bei neuen Bestandsbereichen erhalten")
    func refreshCheckSelection() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        let scan = ScanViewModel()
        for start in [501, 1] {
            let config = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 500,
                                                     selection: [start...(start + 499)])
            try await StoredSearch(url: url, configuration: config).run(profileName: "Test", addOns: .init()) { _ in }
            if start == 501 {
                try await storage.open(url: url)
                #expect(storage.selectCheck(scan: scan))
                await storage.check?.viewModel.preparation?.value
                storage.check?.viewModel.restrictRanges(true)
                #expect(storage.check?.viewModel.within == [.init(start: 501, end: 1_000)])
            } else {
                try await storage.reload()
                let model = try #require(storage.check?.viewModel)
                #expect(model.within == [.init(start: 501, end: 1_000)])
                #expect(model.storedRanges == [1...500, 501...1_000])
                #expect(model.plan?.ranges == [501...1_000])
                // Angrenzende Bereiche verschiedener Läufe prüft der Prüfer zusammenhängend.
                model.restrictRanges(false)
                model.prepare(series: try #require(storage.series.first), storage: storage)
                await model.preparation?.value
                #expect(model.plan?.ranges == [1...1_000])
            }
        }
    }

    @Test("Ungültige Zwischeneingaben sperren den Prüfstart bis zur Korrektur")
    func editingCheckRanges() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 100,
                                                        selection: [101...200, 401...500])
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Test", addOns: .init()) { _ in }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let series = try #require(storage.series.first)
        let model = CheckViewModel(scan: ScanViewModel())
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        model.restrictRanges(true)
        #expect(model.within == [.init(start: 101, end: 500)])
        for text in ["200-101", "0-100", "101-600", "101-200,150-300"] {
            model.within = try RunProfile.EdgeRange.list(text)
            model.prepare(series: series, storage: storage)
            await model.preparation?.value
            #expect(model.plan == nil && model.errorMessage != nil)
        }
        model.within = [.init(start: 101, end: 150)]
        model.prepare(series: series, storage: storage)
        let obsolete = model.preparation
        model.within = [.init(start: 401, end: 450)]
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        await obsolete?.value
        #expect(model.plan?.ranges == [401...450] && model.errorMessage == nil)
        model.within = [.init(start: 101, end: 150)]
        model.run(storage: storage)
        #expect(!model.isRunning && !storage.isSaving)
        #expect(model.plan?.candidates == [101...200, 401...500])
        model.restrictRanges(false)
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        #expect(model.plan?.ranges == [101...200, 401...500])
    }

    @Test("Prüfen in Reihen zählt Pakete, überspringt bestandene Kanten und wiederholt sie in der Nachprüfung")
    func check() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        // Vier Läufe ergeben vier Bestandsbereiche; der Prüfer prüft sie zusammenhängend.
        for start in stride(from: 1, through: 751, by: 250) {
            let euclid = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 250,
                                                     selection: [start...(start + 249)])
            _ = try await StoredSearch(url: url, configuration: euclid).run(profileName: "Suche", addOns: .init()) { _ in }
        }
        try manipulate(url, "DELETE FROM findings WHERE a = 240")
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let series = try #require(storage.series.first)

        var profile = RunProfile()
        profile.search = .init(algorithm: .gaussian, mode: .direct)
        profile.run.workers = 3
        profile.run.rangeSize = 40
        let scan = ScanViewModel()
        scan.profile = profile
        let model = CheckViewModel(scan: scan)
        #expect(model.automaticTuning)
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        #expect(model.storedRanges.count == 4)
        #expect((model.plan?.configuration?.rangeSize ?? .max) <= 1_000)
        model.automaticTuning = false
        model.profile.run.workers = 3
        model.profile.run.rangeSize = 40
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        let plan = try #require(model.plan)
        #expect(plan.ranges == [1...1_000] && plan.packageCount == 25 && !plan.isSelfCheck && model.errorMessage == nil)
        #expect(plan.configuration?.rangeSize == 40 && plan.configuration?.workers == 3)

        model.run(storage: storage)
        #expect(model.isRunning && storage.isSaving)
        await model.task?.value
        #expect(model.errorMessage == nil && !model.isRunning && !storage.isSaving)
        #expect(model.total == 25 && model.checkedCount == 25 && model.matchedCount == 24)
        try await settled { model.saveStatus?.lastSaved != nil && model.saveStatus?.openEdges == 0 }
        #expect(model.phaseProgress?.totalRanges == 25)
        let mismatch = try #require(model.mismatches.first)
        #expect(model.mismatches.count == 1 && mismatch.check.edges == 201...240)
        #expect(mismatch.check.missing == [try #require(Brick(a: 240, b: 117, c: 44))] && mismatch.check.extra.isEmpty)
        #expect(storage.checkRunCount == 1 && storage.checkedEdgeCount == 960)
        // Nach dem Lauf neu vorbereitet: nur das abweichende Prüfpaket bleibt offen.
        #expect(model.plan?.ranges == [201...240])

        model.restrictRanges(true)
        let selection = model.within
        #expect(selection == [.init(start: 1, end: 1_000)])
        model.setRecheck(true, series: series, storage: storage)
        await model.preparation?.value
        #expect(model.plan?.ranges == [1...1_000])
        model.setRecheck(false, series: series, storage: storage)
        await model.preparation?.value
        #expect(model.plan?.ranges == [201...240])
        #expect(model.within == selection)
        model.setRecheck(true, series: series, storage: storage)
        await model.preparation?.value
        model.within = [.init(start: 251, end: 1_000)]
        model.prepare(series: series, storage: storage)
        await model.preparation?.value
        #expect(model.plan?.ranges == [251...1_000])
        model.run(storage: storage)
        await model.task?.value
        #expect(model.checkedCount == 19 && model.matchedCount == 19 && model.mismatches.isEmpty)
        #expect(storage.checkRunCount == 2)
    }

    @Test("Fortsetzen eines abgebrochenen Prüflaufs übernimmt Prüfer und Auswahl und plant nur den Rest")
    func continueCheckRun() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let euclid = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 500)
        _ = try await StoredSearch(url: url, configuration: euclid).run(profileName: "Suche", addOns: .init()) { _ in }
        let seriesName = euclid.contract.series
        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, workers: 1, rangeSize: 100)
        let stored = try StoredCheck(store: SQLiteStore(url: url), reference: seriesName, checker: gauss, within: [1...600])
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await stored.run(profileName: "Abbruch", addOns: .init()) { _ in
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let series = try #require(storage.series.first)
        let run = try #require(storage.runs.first { $0.checkedSeries != nil })
        #expect(run.status == .cancelled)

        let scan = ScanViewModel()
        scan.profile.search = .init(algorithm: .euclid, mode: .direct)
        let model = CheckViewModel(scan: scan)
        model.recheck = true
        #expect(model.continueRun(run, series: series, storage: storage))
        await model.preparation?.value
        #expect(model.errorMessage == nil && !model.recheck && !model.automaticTuning)
        #expect(scan.profile.name == "Abbruch" && scan.profile.search.algorithm == .gaussian)
        #expect(model.within == [.init(start: 1, end: 600)])
        #expect(model.plan?.ranges == [301...600] && model.plan?.configuration?.rangeSize == 100)
        #expect(model.plan?.configuration?.workers == 1)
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

extension StoredScanTests {
    @Test("Scan pausiert vor der Vergabe und behält die Startsperre", arguments: [false, true])
    func pauseScan(saved: Bool) async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let model = ScanViewModel()
        model.profile.run.ranges = [.init(start: 1, end: 1_000)]
        model.profile.run.rangeSize = 100
        model.storesResults = saved
        ScanMode.scan.start(scan: model, storage: storage)
        let control = try #require(model.control)
        let task = try #require(model.scanTask)
        defer { task.cancel() }
        control.pause()
        try await waitForPause(control)
        ScanMode.scan.start(scan: model, storage: storage)
        #expect(model.control === control && model.isScanning)
        #expect(model.rows.isEmpty && storage.isSaving == saved)
        control.resume()
        await task.value
        #expect(model.rows.count == 5 && model.progress == 1)
        #expect(!model.isScanning && !storage.isSaving)
        #expect(storage.runs.count == (saved ? 1 : 0))
        if saved { #expect(storage.runs.first?.status == .finished) }
    }

    @Test("Zweites Fenster kann die gemeinsame Prüfung fortsetzen oder stoppen", arguments: [false, true])
    func pauseCheck(stop: Bool) async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 500, rangeSize: 250)
        try await StoredSearch(url: url, configuration: configuration).run(profileName: "Basis", addOns: .init()) { _ in }
        let storage = StoreViewModel()
        try await storage.open(url: url)
        let scan = ScanViewModel()
        try #require(storage.selectCheck(scan: scan))
        let model = try #require(storage.check?.viewModel)
        await model.preparation?.value
        ScanMode.check.start(scan: scan, storage: storage)
        let task = try #require(model.task)
        defer { task.cancel() }
        let control = try #require(model.control)
        control.pause()
        try await waitForPause(control)
        var second = ScanMode.scan
        second.start(scan: scan, storage: storage)
        #expect(!scan.isScanning && storage.isSaving)
        second.select(.check, scan: scan, storage: storage)
        let observer = try #require(storage.check?.viewModel)
        #expect(observer.control === control)
        if stop { observer.stop() } else { observer.control?.resume() }
        await task.value
        #expect(storage.runs.first?.status == (stop ? .cancelled : .finished))
        #expect(model.checkedCount == (stop ? 0 : model.total) && model.total > 0)
        #expect(!model.isRunning && !storage.isSaving)
    }
}
