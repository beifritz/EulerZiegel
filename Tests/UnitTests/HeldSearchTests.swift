import Foundation
import Testing
@testable import EulerZiegelCore

/// Ungesicherter Lauf: Aussagen im Arbeitsspeicher, Lauf-Eintrag erst beim Sichern (F5).
struct HeldSearchTests {
    /// Rechnet die Konfiguration vollständig und hält alle Batches.
    private func held(_ configuration: EulerCore.Configuration, name: String = "Gehalten") async throws -> HeldSearch {
        var held = HeldSearch(profileName: name, configuration: configuration, addOns: .init())
        try await EulerCore.forEachBatch(configuration, addOns: .init()) { held.add($0) }
        return held
    }

    @Test("Sichern ergibt denselben Bestand wie die Ablage während des Laufs")
    func saveMatchesStoredSearch() async throws {
        let direct = temporaryStoreURL()
        let later = temporaryStoreURL()
        defer { removeStore(direct); removeStore(later) }
        let configuration = try EulerCore.Configuration(from: 1, to: 2_000, workers: 3, rangeSize: 100)
        try await StoredSearch(url: direct, configuration: configuration).run(profileName: "Direkt", addOns: .init()) { _ in }
        let held = try await held(configuration)
        #expect(held.edgeCount == 2_000)
        let store = try SQLiteStore(url: later)
        let run = try #require(try held.save(to: store, seconds: 1.5, complete: true))
        #expect(run.status == .finished && run.seconds == 1.5 && run.profileName == "Gehalten")
        #expect(run.execution?.rangeSize == 100)
        let series = configuration.contract.series
        let reference = try SQLiteStore(url: direct)
        #expect(try store.ranges(series: series).map(\.edges) == [1...2_000])
        #expect(try store.bricks(series: series) == reference.bricks(series: series))
        #expect(!(try store.bricks(series: series)).isEmpty)
    }

    @Test("Die Paketgröße hinterlässt beim Sichern keine Spur")
    func packageSizeLeavesNoTrace() async throws {
        for size in [1, 1_000] {
            let url = temporaryStoreURL()
            defer { removeStore(url) }
            let configuration = try EulerCore.Configuration(from: 1, to: 1_000, workers: 2, rangeSize: size)
            let store = try SQLiteStore(url: url)
            try await held(configuration).save(to: store, seconds: 0, complete: true)
            #expect(try store.ranges(series: configuration.contract.series).map(\.edges) == [1...1_000])
        }
    }

    @Test("Ohne Sichern bleibt die Ablage leer; ohne Aussagen entsteht kein Lauf")
    func nothingWithoutSave() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let store = try SQLiteStore(url: url)
        let configuration = try EulerCore.Configuration(from: 1, to: 500)
        _ = try await held(configuration)
        #expect(try store.runs().isEmpty)
        let empty = HeldSearch(profileName: "Leer", configuration: configuration, addOns: .init())
        #expect(try empty.save(to: store, seconds: 0, complete: true) == nil)
        #expect(try store.runs().isEmpty)
    }

    @Test("Sichern übernimmt nur fehlende Bereiche; Abgelegtes bleibt unverändert (F3)")
    func savesOnlyMissing() async throws {
        let url = temporaryStoreURL()
        let reference = temporaryStoreURL()
        defer { removeStore(url); removeStore(reference) }
        let series = try EulerCore.Configuration(from: 1, to: 1_000).contract.series
        // Parallel abgelegt: 201…300 und 401…600.
        try await StoredSearch(url: url, configuration: EulerCore.Configuration(from: 1, to: 1_000, selection: [201...300, 401...600]))
            .run(profileName: "Parallel", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let before = try store.ranges(series: series)
        let held = try await held(EulerCore.Configuration(from: 1, to: 500, rangeSize: 100))
        let run = try #require(try held.save(to: store, seconds: 1, complete: true))
        let ranges = try store.ranges(series: series)
        #expect(ranges.map(\.edges) == [1...200, 201...300, 301...400, 401...600])
        #expect(ranges.filter { $0.run != run.id }.map(\.edges) == before.map(\.edges))
        // Paketzeiten je zugeschnittenem Stück: 1…100, 101…200, 301…400.
        let id = run.id.uuidString
        #expect(try storedInt(url, "SELECT COUNT(*) FROM package_times WHERE run_id = '\(id)'") == 3)
        #expect(try storedInt(url, "SELECT SUM(end_edge - start_edge + 1) FROM package_times WHERE run_id = '\(id)'") == 300)
        #expect(try storedInt(url, "SELECT SUM(bricks) FROM package_times WHERE run_id = '\(id)'")
                == storedInt(url, "SELECT COUNT(*) FROM findings WHERE a <= 200 OR a BETWEEN 301 AND 400"))
        try await StoredSearch(url: reference, configuration: EulerCore.Configuration(from: 1, to: 600))
            .run(profileName: "Referenz", addOns: .init()) { _ in }
        #expect(try store.bricks(series: series) == SQLiteStore(url: reference).bricks(series: series))
        // Erneutes Sichern findet nichts Fehlendes und legt keinen Lauf an.
        #expect(try held.save(to: store, seconds: 1, complete: true) == nil)
        #expect(try store.runs().count == 2)
    }

    @Test("Zuschneiden behält Ziegel im Stück und teilt die Rechenzeit nach Kanten")
    func pieces() async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000)
        let held = try await held(configuration)
        let batch = try #require(held.batches.first)
        let pieces = HeldSearch.pieces(of: batch, missingIn: try EulerCore.Coverage([1...249, 501...700]))
        #expect(pieces.map(\.edges) == [250...500, 701...1_000])
        #expect(pieces[0].bricks.allSatisfy { (250...500).contains($0.a) })
        #expect(pieces.reduce(0) { $0 + $1.bricks.count } == batch.bricks.filter { !(1...249).contains($0.a) && !(501...700).contains($0.a) }.count)
        let total = batch.elapsed.inSeconds
        #expect(abs(pieces.reduce(0) { $0 + $1.seconds } - total * 551 / 1_000) < 1e-9)
        #expect(HeldSearch.pieces(of: batch, missingIn: try EulerCore.Coverage([1...1_000])).isEmpty)
    }

    @Test("Erweitern hängt weitere Bereiche derselben Reihe an; Sichern ergibt einen Lauf ohne Lücken")
    func extendSameRun() async throws {
        let url = temporaryStoreURL()
        let reference = temporaryStoreURL()
        defer { removeStore(url); removeStore(reference) }
        var held = try await held(EulerCore.Configuration(from: 1, to: 500, rangeSize: 100))
        let wider = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 300)
        let addition = try #require(try wider.remaining(after: held.coverage))
        #expect(addition.selection == [501...1_000])
        held.extend(to: addition)
        try await EulerCore.forEachBatch(addition, addOns: .init()) { held.add($0) }
        #expect(held.coverage.ranges == [1...1_000])
        #expect(held.execution.selection == [1...1_000] && held.execution.rangeSize == 300)
        let store = try SQLiteStore(url: url)
        let run = try #require(try held.save(to: store, seconds: 2, complete: true))
        #expect(run.contract.upperEdge == 1_000)
        let series = wider.contract.series
        #expect(try store.ranges(series: series).map(\.edges) == [1...1_000])
        try await StoredSearch(url: reference, configuration: wider).run(profileName: "Referenz", addOns: .init()) { _ in }
        #expect(try store.bricks(series: series) == SQLiteStore(url: reference).bricks(series: series))
    }

    @Test("Bereiche werden geordnet und überlappende oder angrenzende vereinigt")
    func joinedRanges() {
        #expect(HeldSearch.joined([501...600, 1...100, 101...200, 150...300, 700...700]) == [1...300, 501...600, 700...700])
        #expect(HeldSearch.joined([]).isEmpty)
    }

    @Test("Ein unvollständiger Lauf wird mit Status cancelled gesichert")
    func incompleteIsCancelled() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100)
        var held = HeldSearch(profileName: "Stop", configuration: configuration, addOns: .init())
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await EulerCore.forEachBatch(configuration, addOns: .init()) { batch in
                held.add(batch)
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let store = try SQLiteStore(url: url)
        let run = try #require(try held.save(to: store, seconds: 0.2, complete: false))
        #expect(run.status == .cancelled)
        #expect(try store.ranges(series: configuration.contract.series).reduce(0) { $0 + $1.edges.count } == 300)
    }
}
