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

    @Test("Überschneidet sich eine Aussage mit der Abdeckung, wird nichts geschrieben")
    func overlapWritesNothing() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let first = try EulerCore.Configuration(from: 1, to: 600, selection: [401...600])
        try await StoredSearch(url: url, configuration: first).run(profileName: "Vorher", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let held = try await held(EulerCore.Configuration(from: 1, to: 500, rangeSize: 100))
        #expect(throws: EulerCore.StoreError.overlappingRange(401...500)) {
            try held.save(to: store, seconds: 0, complete: true)
        }
        #expect(try store.runs().count == 1)
        #expect(try store.ranges(series: first.contract.series).map(\.edges) == [401...600])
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
