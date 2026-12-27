import Foundation
import Testing
@testable import EulerZiegelCore

extension ScanViewModel {
    /// Testmodell, dessen Suche alle Ziegel als einen einzigen Bereich liefert.
    convenience init(search: @escaping @Sendable (RunProfile) async throws -> [Brick]) {
        self.init(batchSearch: { profile, deliver in
            let bricks = try await search(profile)
            await deliver(profile.run.span, bricks, nil, nil)
        })
    }
}

/// Hält Testläufe gezielt offen, auch wenn der Aufrufer bereits abgebrochen hat.
private actor SearchGate {
    var pending: [Int: CheckedContinuation<[Brick], any Error>] = [:]
    var cancelled = false

    func run(_ key: Int) async throws -> [Brick] {
        try await withCheckedThrowingContinuation { pending[key] = $0 }
    }

    func contains(_ key: Int) -> Bool { pending[key] != nil }

    func finish(_ key: Int, failure: Bool = false) {
        let continuation = pending.removeValue(forKey: key)
        if failure {
            continuation?.resume(throwing: ProfileError(message: "Verspäteter Fehler"))
        } else {
            continuation?.resume(returning: [Brick(uncheckedA: 240, b: 117, c: 44)])
        }
    }

    func markCancelled() { cancelled = true }
}

/// Obergrenze für Warteschleifen; sie enden, sobald die Bedingung erfüllt ist.
/// Großzügig gewählt, weil parallel laufende Rechentests den MainActor sonst über 5 s verzögern können.
private let lifecycleTimeout: Duration = .seconds(30)

@Suite("GUI-Suchlebenszyklus")
@MainActor
struct ScanLifecycleTests {
    @Test("Fortsetzen übernimmt Reihe oder Lauf in den Scan und schaltet das Sichern ein")
    func continueSeriesAndRun() throws {
        let model = ScanViewModel()
        #expect(model.origin == nil && !model.isEditedSinceOrigin)
        let configuration = try EulerCore.Configuration(from: 10, to: 900, algorithm: .gaussian, mode: .direct,
                                                        workers: 3, rangeSize: 50, priority: .idle,
                                                        selection: [100...200, 400...900])
        let contract = configuration.contract
        let run = SearchRun(profileName: "Lauf", contract: contract,
                            execution: .init(configuration: configuration, addOns: .init()))
        #expect(model.continueRun(run))
        #expect(model.profile.name == "Lauf" && model.storesResults && model.errorMessage == nil)
        #expect(model.originTitle.hasPrefix("Fortsetzen: Lauf vom") && !model.isEditedSinceOrigin)
        model.profile.note = "geändert"
        #expect(model.isEditedSinceOrigin)
        #expect(model.profile.run.ranges == [.init(start: 100, end: 200), .init(start: 400, end: 900)])
        #expect(model.profile.run.workers == 3 && model.profile.run.rangeSize == 50 && model.profile.run.priority == .idle)
        #expect(try model.profile.configuration().contract.series == contract.series)

        model.profile = RunProfile()
        model.storesResults = false
        let series = SQLiteStore.Series(id: 1, name: contract.series, path: contract.path, options: contract.options,
                                        lowerEdge: 10, ranges: 2, edges: 602, gaps: 2, upperEdge: 900, bricks: 0,
                                        selfCheckedEdges: 0, independentEdges: 0, referenceEdges: 0, externalEdges: 0, mismatchedEdges: 0,
                                        checkCount: 0, leastChecks: 0, mostChecks: 0, damagedRanges: 0)
        #expect(model.continueSeries(series, profileName: "Letzter Lauf"))
        #expect(model.profile.name == "Letzter Lauf")
        #expect(model.originTitle == "Fortsetzen: Reihe 1" && !model.isEditedSinceOrigin)
        #expect(model.profile.run.ranges == [.init(start: 10, end: 900)] && model.storesResults)
        #expect(model.profile.search.minEdge == 10 && model.profile.search.algorithm == .gaussian)

        // Eine Reihe, die der heutige Core anders benennt, ändert das Profil nicht und meldet den Grund.
        let before = model.profile
        let legacy = SQLiteStore.Series(id: 2, name: "brute-force/direct parity=off,residues=off ab 1",
                                        path: "brute-force/direct", options: ["parity": "off", "residues": "off"],
                                        lowerEdge: 1, ranges: 1, edges: 100, gaps: 0, upperEdge: 100, bricks: 0,
                                        selfCheckedEdges: 0, independentEdges: 0, referenceEdges: 0, externalEdges: 0, mismatchedEdges: 0,
                                        checkCount: 0, leastChecks: 0, mostChecks: 0, damagedRanges: 0)
        #expect(!model.continueSeries(legacy))
        #expect(model.profile == before && model.errorMessage != nil)
        #expect(model.originTitle == "Fortsetzen: Reihe 1")
    }

    @Test("Wiederholen übernimmt den Lauf samt Add-ons ohne Datenbank; Lücken werden zur Auswahl")
    func repeatRunAndGaps() throws {
        let model = ScanViewModel()
        model.automaticTuning = true
        model.storesResults = true
        model.profile.note = "alt"
        let configuration = try EulerCore.Configuration(from: 10, to: 900, algorithm: .bruteForce, mode: .sidePairs,
                                                        workers: 3, rangeSize: 50, priority: .alongside,
                                                        selection: [100...200, 400...900])
        var addOns = RunProfile.AddOns()
        addOns.general.progress = false
        addOns.general.signposts = true
        addOns.path.sidePairCapacity = 64
        addOns.path.filterStatistics = true
        var source = RunProfile()
        source.addOns = addOns
        let run = SearchRun(profileName: "Vergleich", contract: configuration.contract,
                            execution: .init(configuration: configuration, addOns: source.coreAddOns()))
        #expect(model.repeatRun(run))
        #expect(model.profile.name == "Vergleich" && model.profile.note.isEmpty && model.profile.addOns == addOns)
        #expect(model.profile.run.workers == 3 && model.profile.run.rangeSize == 50 && model.profile.run.priority == .alongside)
        #expect(model.profile.run.ranges == [.init(start: 100, end: 200), .init(start: 400, end: 900)])
        #expect(!model.storesResults && !model.automaticTuning)
        #expect(model.originTitle.hasPrefix("Wiederholen: Lauf vom") && !model.isEditedSinceOrigin)
        #expect(try model.profile.configuration().contract == configuration.contract)
        #expect(try ScanViewModel.profile(repeating: run) == model.profile)

        // Textform der Laufdaten: „-“ schaltet alle aus, Fortschritt zählt nur mit Objekt.
        #expect(!ScanViewModel.addOns(from: "-").enabled)
        let progress = EulerCore.Progress(configuration: configuration)
        #expect(ScanViewModel.addOns(from: SearchRun.Execution.text(RunProfile().coreAddOns(progress: progress))) == RunProfile.AddOns())

        let contract = configuration.contract
        let series = SQLiteStore.Series(id: 4, name: contract.series, path: contract.path, options: contract.options,
                                        lowerEdge: 10, ranges: 2, edges: 602, gaps: 2, upperEdge: 900, bricks: 0,
                                        selfCheckedEdges: 0, independentEdges: 0, referenceEdges: 0, externalEdges: 0, mismatchedEdges: 0,
                                        checkCount: 0, leastChecks: 0, mostChecks: 0, damagedRanges: 0)
        #expect(!model.continueGaps(series, gaps: []) && model.errorMessage != nil)
        #expect(model.continueGaps(series, gaps: [10...99, 201...399], profileName: "Letzter Lauf"))
        #expect(model.profile.run.ranges == [.init(start: 10, end: 99), .init(start: 201, end: 399)])
        #expect(model.profile.name == "Letzter Lauf" && model.storesResults && model.originTitle == "Lücken: Reihe 4")
    }

    @Test("Kleinste Kante bleibt im Profil erhalten und begrenzt den Scan")
    func minimumEdge() async throws {
        let model = ScanViewModel()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        model.profile.run.ranges = [.init(start: 240, end: 240)]
        model.profile.search.minEdge = 44
        try RunProfileStore.save(model.makeProfile(), to: url)
        model.profile.search.minEdge = 1
        model.loadProfile(from: url)
        #expect(model.profile.search.minEdge == 44)
        for minimum in [44, 45] {
            model.profile.search.minEdge = minimum
            model.scan()
            await model.scanTask?.value
            #expect(model.errorMessage == nil)
            #expect(model.brickCount == (minimum == 44 ? 1 : 0))
        }
        for invalid in [0, 241] {
            model.profile.search.minEdge = invalid
            #expect(throws: ProfileError.self) { try model.makeProfile() }
        }
    }


    private func waitForStart(_ gate: SearchGate, key: Int) async throws {
        let deadline = ContinuousClock.now.advanced(by: lifecycleTimeout)
        while !(await gate.contains(key)), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        try #require(await gate.contains(key))
    }

    @Test("Stop erreicht Rechentask und alte Abschlüsse überschreiben Neustart nicht",
          arguments: [false, true])
    func stopAndRestart(oldFails: Bool) async throws {
        let gate = SearchGate()
        let model = ScanViewModel { profile in
            try await withTaskCancellationHandler {
                try await gate.run(profile.run.span.upperBound)
            } onCancel: {
                Task { await gate.markCancelled() }
            }
        }
        model.profile.run.ranges = [.init(start: 1, end: 240)]
        model.scan()
        let oldTask = model.scanTask
        try await waitForStart(gate, key: 240)
        model.stop()
        #expect(!model.isScanning)
        #expect(model.resultDescription == "Abgebrochen – Ergebnis unvollständig")
        model.stop()

        model.profile.run.ranges = [.init(start: 1, end: 480)]
        model.scan()
        let newTask = model.scanTask
        try await waitForStart(gate, key: 480)
        await gate.finish(240, failure: oldFails)
        await oldTask?.value
        #expect(model.isScanning)
        #expect(model.brickCount == 0)
        #expect(model.errorMessage == nil)
        #expect(model.resultDescription.isEmpty)

        let deadline = ContinuousClock.now.advanced(by: lifecycleTimeout)
        while !(await gate.cancelled), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(await gate.cancelled)
        await gate.finish(480)
        await newTask?.value
        #expect(!model.isScanning)
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
    }

    @Test("Nach Stop eines parallelen Brute-Force-Laufs startet ein einzelnes Paket",
          arguments: [EulerCore.Mode.direct, .sidePairs])
    func restartBruteForce(mode: EulerCore.Mode) async throws {
        let model = ScanViewModel()
        model.profile.search = .init(algorithm: .bruteForce, mode: mode, options: ["lowerBound": "off"])
        model.profile.run.workers = 42
        model.profile.run.rangeSize = 250
        model.profile.run.ranges = [.init(start: 1, end: 12_000)]
        model.scan()
        defer { model.stop() }
        let deadline = ContinuousClock.now.advanced(by: lifecycleTimeout)
        while model.activePackageCount == 0, model.isScanning, ContinuousClock.now < deadline {
            // Wie ein Klick auf Stop unabhängig vom ausgelasteten Rechenpool warten.
            await withCheckedContinuation { continuation in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { continuation.resume() }
            }
        }
        try #require(model.activePackageCount > 0)
        model.stop()
        model.profile.search = mode == .direct
            ? .init(algorithm: .gaussian, mode: .direct)
            : .init(algorithm: .bruteForce, mode: .direct, options: ["lowerBound": "off"])
        model.profile.run.workers = 8
        model.profile.run.rangeSize = 1_000
        model.profile.run.ranges = [.init(start: 1, end: 1_000)]
        model.scan()
        let timeout = ContinuousClock.now.advanced(by: lifecycleTimeout)
        while model.isScanning, ContinuousClock.now < timeout {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!model.isScanning)
        #expect(model.errorMessage == nil)
        #expect(model.brickCount == 5)
    }

    @Test("Tabelle entspricht der Referenz und sortiert jede Kante numerisch")
    func tableSorting() async throws {
        let model = ScanViewModel()
        model.profile.run.ranges = [.init(start: 1, end: 1000)]
        model.scan()
        await model.scanTask?.value
        let expected = try BruteForce.DirectSearch.scan(from: 1, to: 1000, filters: []).filter(\.isPrimitive)
        #expect(model.rows.map(\.brick) == expected)
        #expect(model.brickCount == 5)
        let ids = Set(model.rows.map(\.id))
        for key in [\BrickRow.a, \BrickRow.b, \BrickRow.c] {
            for order in [SortOrder.forward, .reverse] {
                model.sortOrder = [KeyPathComparator(key, order: order)]
                let values = model.rows.map { $0[keyPath: key] }
                #expect(values == (order == .forward ? values.sorted() : values.sorted(by: >)))
                #expect(Set(model.rows.map(\.id)) == ids)
                #expect(model.brickCount == 5)
            }
        }
        let savedOrder = model.sortOrder
        model.profile.run.ranges = [.init(start: 1, end: 240)]
        model.scan()
        #expect(model.rows.isEmpty)
        await model.scanTask?.value
        #expect(model.rows.map(\.brick) == [Brick(uncheckedA: 240, b: 117, c: 44)])
        #expect(model.sortOrder == savedOrder)
        model.profile.run.ranges = [.init(start: 1, end: 3)]
        model.scan()
        await model.scanTask?.value
        #expect(model.rows.isEmpty)
        #expect(model.brickCount == 0)
    }

    @Test("Zu große Grenze startet keine Berechnung")
    func invalidUpperBound() {
        let model = ScanViewModel { _ in
            Issue.record("Suche trotz ungültiger Grenze gestartet")
            return []
        }
        model.profile.run.ranges = [.init(start: 1, end: EulerCore.maximumEdge + 1)]
        model.scan()
        #expect(model.scanTask == nil)
        #expect(!model.isScanning)
        #expect(model.errorMessage?.contains(String(EulerCore.maximumEdge)) == true)
    }

    @Test("Suchfehler wird angezeigt und gibt Bedienung frei")
    func searchFailure() async {
        let model = ScanViewModel { _ in throw ProfileError(message: "Testfehler") }
        model.scan()
        await model.scanTask?.value
        #expect(!model.isScanning)
        #expect(model.errorMessage == "Testfehler")
    }

    @Test("Alle Verfahren verwenden den asynchronen Core",
          arguments: [EulerCore.Algorithm.euclid, .bruteForce, .gaussian])
    func knownBrick(algorithm: EulerCore.Algorithm) async {
        let model = ScanViewModel()
        model.profile.search.algorithm = algorithm
        model.profile.run.ranges = [.init(start: 1, end: 240)]
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(!model.isScanning)
        #expect(model.errorMessage == nil)
    }
}

@Test("Ergebnisseiten begrenzen und korrigieren Seitenindizes")
func resultPageBoundaries() {
    let empty = ResultPage(count: 0, requestedIndex: 99)
    #expect(empty.pageCount == 1)
    #expect(empty.index == 0)
    #expect(empty.range == 0..<0)
    let exact = ResultPage(count: 1_000, requestedIndex: 0)
    #expect(exact.pageCount == 1)
    #expect(exact.range == 0..<1_000)
    let last = ResultPage(count: 2_001, requestedIndex: 100)
    #expect(last.pageCount == 3)
    #expect(last.index == 2)
    #expect(last.range == 2_000..<2_001)
    let before = ResultPage(count: 2_001, requestedIndex: -1)
    #expect(before.index == 0)
    #expect(before.range == 0..<1_000)
    let afterFiltering = ResultPage(count: 500, requestedIndex: 2)
    #expect(afterFiltering.index == 0)
    #expect(afterFiltering.range == 0..<500)
}

@Test("Live-Ergebnisse und Fortschritt bleiben nach Stop erhalten")
@MainActor
func liveResultsAndStop() async throws {
    let gate = SearchGate()
    let brick = Brick(uncheckedA: 240, b: 117, c: 44)
    let model = ScanViewModel(batchSearch: { _, deliver in
        await deliver(1...100, [brick], nil, nil)
        _ = try await gate.run(1)
        await deliver(101...240, [], nil, nil)
    })
    model.profile.run.ranges = [.init(start: 1, end: 240)]
    model.scan()
    let task = model.scanTask
    let deadline = ContinuousClock.now.advanced(by: lifecycleTimeout)
    while !(await gate.contains(1)), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await gate.contains(1))
    #expect(model.rows.map(\.brick) == [brick])
    #expect(model.progress == 100.0 / 240.0)
    model.stop()
    let elapsed = model.elapsed
    #expect(model.rows.map(\.brick) == [brick])
    #expect(model.resultDescription.contains("unvollständig"))
    await gate.finish(1)
    await task?.value
    #expect(model.elapsed == elapsed)
    #expect(model.progress == 100.0 / 240.0)
}

@Test("Stop übernimmt auch noch gepufferte Bereiche")
@MainActor
func stopFlushesPendingRows() async throws {
    let gate = SearchGate()
    let first = Brick(uncheckedA: 240, b: 117, c: 44)
    let second = Brick(uncheckedA: 480, b: 234, c: 88)
    let model = ScanViewModel(batchSearch: { _, deliver in
        await deliver(1...100, [first], nil, nil)
        await deliver(101...200, [second], nil, nil)
        _ = try await gate.run(1)
    })
    model.profile.run.ranges = [.init(start: 1, end: 480)]
    model.scan()
    let task = model.scanTask
    let deadline = ContinuousClock.now.advanced(by: lifecycleTimeout)
    while !(await gate.contains(1)), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await gate.contains(1))
    model.stop()
    #expect(model.rows.map(\.brick) == [first, second])
    #expect(model.progress == 200.0 / 480.0)
    await gate.finish(1)
    await task?.value
    #expect(model.rows.map(\.brick) == [first, second])
}

@Test("Gepufferte Bereiche werden vollständig sortiert übernommen")
@MainActor
func bufferedRowsArePublished() async throws {
    let first = Brick(uncheckedA: 240, b: 117, c: 44)
    let second = Brick(uncheckedA: 480, b: 234, c: 88)
    let third = Brick(uncheckedA: 693, b: 480, c: 140)
    let model = ScanViewModel(batchSearch: { _, deliver in
        await deliver(1...100, [third], nil, nil)
        await deliver(101...200, [second], nil, nil)
        try await Task.sleep(for: .milliseconds(450))
        await deliver(201...300, [first], nil, nil)
    })
    model.profile.run.ranges = [.init(start: 1, end: 1000)]
    model.scan()
    await model.scanTask?.value
    #expect(model.rows.map(\.brick) == [first, second, third])
    #expect(model.receivedBrickCount == 3)
    #expect(model.progress == 1)
}

@Test("Ziegeldetails berechnen Volumen ohne Int-Überlauf und endliche Diagonalen")
func brickDetailsArithmetic() throws {
    let row = BrickRow(brick: Brick(uncheckedA: 240, b: 117, c: 44))
    #expect(row.volume == 1_235_520)
    #expect(row.faceDiagonalAB == 267)
    #expect(row.faceDiagonalAC == 244)
    #expect(row.faceDiagonalBC == 125)
    #expect(abs(row.spaceDiagonal - 270.601182554851) < 0.000001)
    let scale = EulerCore.maximumEdge / 240
    let large = BrickRow(brick: try #require(Brick(a: 240 * scale, b: 117 * scale, c: 44 * scale)))
    #expect(large.volume == Decimal(1_235_520) * Decimal(scale) * Decimal(scale) * Decimal(scale))
    #expect(large.spaceDiagonal.isFinite)
    #expect(large.relativeB == 117.0 / 240.0)
    #expect(large.relativeC == 44.0 / 240.0)
}

extension ScanLifecycleTests {
    @Test @MainActor func guiKeepsExplicitAlgorithm() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let profile = RunProfile(name: "SidePair", ranges: [.init(start: 1, end: 240)], algorithm: .bruteForce,
                                 workers: 3, rangeSize: 71, options: ["parity": "on", "residues": "on"])
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
        model.profile.search.mode = .direct
        let reference = try model.makeProfile()
        #expect(reference.run.workers == 3)
        #expect(reference.run.rangeSize == 71)
        #expect(reference.search.options == ["parity": "on", "residues": "on"])
        model.profile.search.algorithm = .euclid
        #expect(throws: (any Error).self) { try model.makeProfile() }
        model.profile.search.options = [:]
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(model.errorMessage == nil)
        model.profile.search.mode = .sidePairs
        model.profile.search.algorithm = .bruteForce
        model.profile.search.options = ["residues": "on"]
        model.profile.search.algorithm = .euclid
        // Optionen anderer Suchwege sind ein Fehler des Suchvertrags; die GUI setzt sie beim Wechsel zurück.
        #expect(throws: (any Error).self) { try model.makeProfile() }
    }
}

@Test("GUI summiert die Tripelzahl je Bereich; ohne Zählung bleibt sie nil")
@MainActor
func guiTripletCount() async throws {
    let model = ScanViewModel(batchSearch: { _, deliver in
        await deliver(1...100, [], nil, 7)
        await deliver(101...200, [], nil, 5)
    })
    model.profile.run.ranges = [.init(start: 1, end: 200)]
    model.scan()
    await model.scanTask?.value
    #expect(model.tripletCount == 12)
    let empty = ScanViewModel(batchSearch: { _, deliver in await deliver(1...200, [], nil, nil) })
    empty.profile.run.ranges = [.init(start: 1, end: 200)]
    empty.scan()
    await empty.scanTask?.value
    #expect(empty.tripletCount == nil)
}

@Test("GUI summiert die Filterstatistik je Bereich und setzt sie beim Neustart zurück")
@MainActor
func guiFilterStatistics() async throws {
    var first = EulerCore.FilterStatistics()
    first.candidates = 100; first.parityRejected = 25; first.residueRejected = 30; first.squareChecks = 45; first.hits = 2
    var second = EulerCore.FilterStatistics()
    second.candidates = 60; second.lowerBoundRejected = 16; second.squareChecks = 44; second.hits = 1
    let model = ScanViewModel(batchSearch: { [first, second] _, deliver in
        await deliver(1...100, [], first, nil)
        await deliver(101...200, [], second, nil)
    })
    model.profile.search.algorithm = .bruteForce
    model.profile.run.ranges = [.init(start: 1, end: 200)]
    model.scan()
    await model.scanTask?.value
    let total = try #require(model.filterStatistics)
    #expect(total == first + second)
    #expect(model.searchedCombinations == FilterStatisticsText.combinations(in: 1...200, minimum: 1))
    model.profile.search.algorithm = .gaussian
    let path = try #require(model.runSettings?.configuration.path)
    // Die Laufeinstellungen zeigen den gestarteten Lauf, nicht den geänderten Editor.
    #expect(path.algorithm == .bruteForce)
    #expect(model.runSettings?.configuration.selection == [1...200])
    #expect(FilterStatisticsText.summary(total, for: path).contains("Kandidaten 160"))
    #expect(total.lowerBoundRejected == 16)
    #expect(FilterStatisticsText.summary(total, for: path).contains("Unterkante 16 (10"))
    let empty = ScanViewModel(batchSearch: { _, deliver in await deliver(1...200, [], nil, nil) })
    empty.profile.run.ranges = [.init(start: 1, end: 200)]
    empty.scan()
    await empty.scanTask?.value
    #expect(empty.filterStatistics == nil)
}

@Test("Filtergruppen passen zum Suchweg und verwenden jeden Zähler nur einmal", arguments: EulerCore.Path.all)
func filterGroupsMatchPath(_ path: EulerCore.Path) {
    let counters = path.filterGroups.flatMap(\.counters)
    #expect(!counters.isEmpty == path.addOns.contains(.filterStatistics))
    #expect(Set(counters.map(\.field)).count == counters.count)
    #expect(counters.filter(\.showsProgress).count == (counters.isEmpty ? 0 : 2))
    let empty = EulerCore.FilterStatistics()
    #expect(FilterStatisticsText.summary(empty, for: path) == "keine Schritte")
    #expect(FilterStatisticsText.progress(empty, for: path) == nil)
}

@Test("Der Suchweg bestimmt die Bedeutung gemischter Rohwerte und die Basis gesparter Prüfungen")
func filterGroupsSelectCounters() throws {
    let brute = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .sidePairs))
    let euclid = try #require(EulerCore.Path.find(algorithm: .euclid, mode: .sidePairs))
    var values = EulerCore.FilterStatistics()
    values.candidates = 100
    values.hits = 7
    values.pairChecks = 30
    values.pairHits = 2
    values.primitiveSavedPairChecks = 10
    values.primitiveSkippedPairs = 5
    let text = FilterStatisticsText.summary(values, for: brute)
    #expect(text.contains("Treffer 7 | Paarprüfungen 30 | Ziegel 2"))
    #expect(text.contains("Paarprüfungen gespart 10 (25"))
    #expect(FilterStatisticsText.progress(values, for: brute) == "Kandidaten 100 | Treffer 7")
    #expect(FilterStatisticsText.progress(values, for: euclid) == "Paarprüfungen 30 | Treffer 2")
    let pairs = FilterStatisticsText.summary(values, for: euclid)
    #expect(!pairs.contains("Kandidaten") && !pairs.contains("Kanten übersprungen"))
    #expect(pairs.contains("Skalierungen ≡ 2 (mod 4) 5"))
}

@Test("Anteile an den Kantenkombinationen behalten drei gültige Stellen und eine feste Breite")
func combinationShareText() {
    // Prozentformat und Zehnerpotenz trennen „%“ mit einem geschützten Leerzeichen.
    let texts = [0.25, 0.000251, 0.0000124, 2.41e-15, 9.999e-10, 0].map { FilterStatisticsText.combinationShareText($0).replacingOccurrences(of: "\u{00A0}", with: " ") }
    #expect(texts == ["25,0 %", "0,0251 %", "1,24 · 10⁻³ %", "2,41 · 10⁻¹³ %", "1,00 · 10⁻⁷ %", "0 %"])
}

@Test("Zeilen der Filterstatistik folgen dem Suchweg und tragen Text und Diagramm")
func filterStatisticsRows() throws {
    let brute = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .sidePairs))
    var values = EulerCore.FilterStatistics()
    values.candidates = 100
    values.parityRejected = 25
    values.nonPrimitiveHits = 3
    let rows = FilterStatisticsText.rows(values, for: brute)
    // Die Gruppe nur mit Paarprüfungen und Ziegeln bleibt ohne Schritte weg, Nullen in belegten Gruppen bleiben.
    #expect(rows.map(\.label).contains("Residuen"))
    #expect(!rows.map(\.label).contains("Ziegel"))
    #expect(rows.map(\.id) == Array(rows.indices))
    #expect(rows.first { $0.label == "Parität" }?.share == 0.25)
    #expect(rows.first { $0.label == "Kandidaten" }?.share == nil)
    #expect(rows.last?.groupTitle == "Primitiv")
    #expect(FilterStatisticsText.text(rows[0]) == "Kandidaten 100")
    #expect(FilterStatisticsText.rows(.init(), for: brute).isEmpty)
}

@Test("Kantenkombinationen im Bereich zählen alle a > b > c ≥ Untergrenze und tragen ihren Anteil")
func filterStatisticsCombinations() throws {
    func counted(_ range: ClosedRange<Int>, minimum: Int) -> Double {
        var count = 0
        for a in range where a - minimum >= 2 {
            for b in minimum..<a { count += b - minimum }
        }
        return Double(count)
    }
    for (range, minimum) in [(1...60, 1), (20...45, 1), (30...70, 12), (1...2, 1), (5...5, 5)] {
        #expect(FilterStatisticsText.combinations(in: range, minimum: minimum) == counted(range, minimum: minimum))
    }
    // N(X) = C(X, 3): bis 2000 sind es 1.331.334.000 Kantenkombinationen.
    #expect(FilterStatisticsText.combinations(in: 1...2_000, minimum: 1) == 1_331_334_000)
    // Angrenzende Bereiche summieren sich zum Gesamtbereich.
    #expect(FilterStatisticsText.combinations(in: 1...100, minimum: 1) + FilterStatisticsText.combinations(in: 101...200, minimum: 1)
            == FilterStatisticsText.combinations(in: 1...200, minimum: 1))
    let path = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .direct))
    var values = EulerCore.FilterStatistics()
    values.candidates = 500
    let rows = FilterStatisticsText.rows(values, for: path, combinations: 1_000)
    #expect(rows.first?.combinationShare == 0.5)
    #expect(FilterStatisticsText.rows(values, for: path).first?.combinationShare == nil)
}

@Test("Text der Filterstatistik mit Anteilen und Hinweis für andere Suchwege")
func filterStatisticsText() throws {
    let brute = try #require(EulerCore.Path.find(algorithm: .bruteForce, mode: .direct))
    let gaussian = try #require(EulerCore.Path.find(algorithm: .gaussian, mode: .direct))
    let euclid = try #require(EulerCore.Path.find(algorithm: .euclid, mode: .sidePairs))
    var statistics = EulerCore.FilterStatistics()
    statistics.candidates = 200; statistics.parityRejected = 50; statistics.residueRejected = 62; statistics.squareChecks = 88; statistics.hits = 3
    let text = FilterStatisticsText.summary(statistics, for: brute)
    #expect(text.contains("Kandidaten 200"))
    #expect(text.contains("Parität 50 (25"))
    #expect(text.contains("Quadratprüfungen 88 (44"))
    #expect(text.hasSuffix("Treffer 3"))
    #expect(!text.contains("Skalierungen"))
    var gauss = EulerCore.FilterStatistics()
    gauss.scales = 40; gauss.unusableScales = 10; gauss.masks = 30; gauss.partners = 12; gauss.largerPartners = 18; gauss.pairChecks = 20; gauss.pairHits = 1
    #expect(FilterStatisticsText.progress(statistics, for: brute) == "Kandidaten 200 | Treffer 3")
    #expect(FilterStatisticsText.progress(gauss, for: gaussian) == "Paarprüfungen 20 | Treffer 1")
    var pairs = EulerCore.FilterStatistics()
    #expect(FilterStatisticsText.progress(pairs, for: euclid) == nil)
    pairs.pairChecks = 42
    pairs.pairHits = 2
    #expect(FilterStatisticsText.progress(pairs, for: euclid) == "Paarprüfungen 42 | Treffer 2")
    let gaussText = FilterStatisticsText.summary(gauss, for: gaussian)
    #expect(gaussText.hasPrefix("Skalierungen 40 | unbrauchbar 10 (25"))
    #expect(gaussText.contains("größer als a 18") && gaussText.hasSuffix("Treffer 1"))
    #expect(!gaussText.contains("Kandidaten"))
    var profile = RunProfile()
    profile.addOns.path.filterStatistics = true
    profile.search.algorithm = .euclid
    #expect(FilterStatisticsText.unavailableHint(for: profile) != nil)
    profile.search.algorithm = .bruteForce
    #expect(FilterStatisticsText.unavailableHint(for: profile) == nil)
    profile.addOns.path.filterStatistics = false
    profile.search.algorithm = .euclid
    #expect(FilterStatisticsText.unavailableHint(for: profile) == nil)
}

@Suite("Lieferungseingang des Scans")
struct ScanInboxTests {
    @Test("Eingang bündelt Lieferungen ohne MainActor und gibt sie einmal ab")
    func bundles() async throws {
        let inbox = ScanInbox()
        let bricks = try [(240, 117, 44), (275, 252, 240)].map { try #require(Brick(a: $0.0, b: $0.1, c: $0.2)) }
        // Parallele Lieferungen wie aus dem Core, ohne Wechsel auf den MainActor.
        await withTaskGroup(of: Void.self) { group in
            for (index, brick) in bricks.enumerated() {
                group.addTask { inbox.deliver(index * 100 + 1 ... index * 100 + 100, [brick], nil, 3) }
            }
        }
        let contents = inbox.take()
        #expect(contents.batches == 2)
        #expect(contents.edges == 200)
        #expect(contents.triplets == 6)
        #expect(Set(contents.bricks) == Set(bricks))
        #expect(inbox.take().batches == 0)
    }
}

@Suite("Lieferungseingang der Prüfung")
struct CheckInboxTests {
    @Test("Eingang sammelt Batches und Prüfergebnisse ohne MainActor und gibt sie einmal ab")
    func bundles() async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 400, algorithm: .gaussian, workers: 2, rangeSize: 100)
        let inbox = CheckInbox(configuration: configuration)
        let brick = try #require(Brick(a: 240, b: 117, c: 44))
        let statistics = { var counts = EulerCore.FilterStatistics(); counts.hits = 1; return counts }()
        // Teilstücke zweier Pakete, parallel wie aus dem Core.
        await withTaskGroup(of: Void.self) { group in
            for range in [201...250, 251...300, 301...400] {
                group.addTask {
                    inbox.deliver(EulerCore.Batch(edges: range, bricks: range.contains(240) ? [brick] : [], tripletCount: 2,
                                                  filterStatistics: statistics, contract: configuration.contract, elapsed: .zero))
                }
            }
            group.addTask { inbox.deliver(EulerCore.Check(edges: 201...300, stored: [], found: [brick])) }
        }
        let contents = inbox.take()
        #expect(Set(contents.started) == [201, 301] && contents.started.count == 3)
        #expect(contents.bricks == 1 && contents.triplets == 6 && contents.statistics?.hits == 3)
        #expect(contents.combinations == FilterStatisticsText.combinations(in: 201...400, minimum: 1))
        #expect(contents.checks.count == 1 && contents.checks.first?.isMatch == false)
        #expect(inbox.take().checks.isEmpty && inbox.take().started.isEmpty)
    }
}
