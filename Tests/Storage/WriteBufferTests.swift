import Foundation
import Synchronization
import Testing
@testable import EulerZiegelCore

@Suite("Schreibpuffer der Ablage", .timeLimit(.minutes(1)))
struct WriteBufferTests {
    /// Gesicherte Bereiche in Meldereihenfolge.
    final class SavedLog: Sendable {
        private let ranges = Mutex<[ClosedRange<Edge>]>([])
        func append(_ written: [ClosedRange<Edge>]) { ranges.withLock { $0 += written } }
        var all: [ClosedRange<Edge>] { ranges.withLock { $0 } }
    }

    /// Liefert genau einmal true.
    final class Flag: Sendable {
        private let value = Mutex(false)
        func set() { value.withLock { $0 = true } }
        var isSet: Bool { value.withLock { $0 } }
    }

    final class Once: Sendable {
        private let done = Mutex(false)
        func first() -> Bool { done.withLock { defer { $0 = true }; return !$0 } }
    }

    private func batch(_ edges: ClosedRange<Edge>, _ configuration: EulerCore.Configuration,
                       bricks: [Brick] = [], triplets: Int? = nil) -> EulerCore.Batch {
        EulerCore.Batch(edges: edges, bricks: bricks, tripletCount: triplets,
                        contract: configuration.contract, elapsed: .milliseconds(edges.count))
    }

    /// Wartet auf eine Bedingung. Die Frist ist großzügig wie bei `waitForPause`, weil im
    /// parallelen Gesamtlauf schon das Einplanen des Wächters Sekunden dauern kann.
    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(45)
        while !condition() && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(5)) }
        try #require(condition())
    }

    @Test("Angrenzende Teilstücke vereinigen sich über Paketgrenzen, Lücken trennen")
    func joinAdjacent() throws {
        let config = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 100)
        let parts = [101...150, 1...40, 151...200, 41...100, 201...210, 250...260].map { batch($0, config) }
        let joined = StoredSearch.joinedAdjacent(parts.map(StoredSearch.Delivery.init))
        #expect(joined.map(\.batch.edges) == [1...210, 250...260])
        // Die Paketzeiten bleiben je Teilstück erhalten.
        #expect(joined.map { $0.packages.map(\.edges) } == [[1...40, 41...100, 101...150, 151...200, 201...210], [250...260]])
        #expect(config.package(containing: 150) == 101...200)
        #expect(config.package(containing: 300) == 201...300 && config.package(containing: 301) == nil)
        let selected = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 100, selection: [5...250, 400...420])
        #expect(selected.package(containing: 210) == 201...250 && selected.package(containing: 300) == nil)
        #expect(Array(selected.workRanges) == [5...100, 101...200, 201...250, 400...400, 401...420])
    }

    @Test("Vereinigen summiert Ziegel, Tripel und Rechenzeit")
    func joined() throws {
        let config = try EulerCore.Configuration(from: 1, to: 300, rangeSize: 300)
        let brick = try #require(Brick(a: 240, b: 117, c: 44))
        let joined = batch(1...200, config, triplets: 2).joined(with: batch(201...300, config, bricks: [brick], triplets: 3))
        #expect(joined.edges == 1...300 && joined.bricks == [brick])
        #expect(joined.tripletCount == 5 && joined.elapsed == .milliseconds(300))
    }

    @Test("Ohne Folgelieferung sichert die Frist")
    func window() async throws {
        let log = SavedLog()
        let buffer = WriteBuffer<ClosedRange<Edge>>(policy: .init(window: .milliseconds(50)), record: { $0 },
                                                    saved: log.append)
        try await buffer.drive(control: nil) {
            try buffer.add(1...10)
            #expect(log.all.isEmpty)
            try await waitUntil { log.all == [1...10] }
        }
        #expect(log.all == [1...10])
    }

    @Test("Ein voller Puffer sichert beim Hinzufügen")
    func limit() throws {
        let log = SavedLog()
        let buffer = WriteBuffer<ClosedRange<Edge>>(policy: .init(window: .seconds(60), limit: 3), record: { $0 },
                                                    saved: log.append)
        try buffer.add(1...10)
        try buffer.add(11...20)
        #expect(log.all.isEmpty)
        try buffer.add(21...30)
        #expect(log.all == [1...10, 11...20, 21...30])
    }

    @Test("Eine langsame Ablage bremst den Lieferanten, ohne Teile zu verlieren")
    func slowStore() async throws {
        let log = SavedLog()
        let buffer = WriteBuffer<ClosedRange<Edge>>(policy: .init(window: .milliseconds(10), limit: 2), record: { range in
            Thread.sleep(forTimeInterval: 0.02)
            return range
        }, saved: log.append)
        let parts = (0..<10).map { $0 * 10 + 1...$0 * 10 + 10 }
        let started = ContinuousClock.now
        try await buffer.drive(control: nil) {
            for part in parts { try buffer.add(part) }
        }
        #expect(started.duration(to: .now) >= .milliseconds(200))
        #expect(log.all.sorted { $0.lowerBound < $1.lowerBound } == parts)
    }

    @Test("Eine bestätigte Pause sichert sofort, nicht erst nach der Frist, und meldet das Ende des Sicherns")
    func pauseSaves() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let config = try EulerCore.Configuration(from: 1, to: 20_000, workers: 1, rangeSize: 1_000, tick: .milliseconds(20))
        let stored = try StoredSearch(url: url, configuration: config)
        let control = EulerCore.RunControl()
        let log = SavedLog()
        let once = Once()
        let pauseSaved = Flag()
        let run = Task {
            try await stored.run(profileName: "Pause", addOns: .init(), control: control,
                                 saving: .init(window: .seconds(60)), saved: log.append,
                                 pauseSaved: { pauseSaved.set() }) { _ in
                if once.first() { control.pause() }
            }
        }
        try await waitUntil { control.state != .running }
        try await waitForPause(control)
        // Die Meldung kommt erst nach dem Sichern; danach ist der Bestand vollständig abgelegt.
        try await waitUntil { pauseSaved.isSet }
        #expect(!log.all.isEmpty)
        let coverage = try SQLiteStore(url: url).coverage(for: config.contract).ranges
        #expect(coverage == log.all.sorted { $0.lowerBound < $1.lowerBound })
        control.resume()
        _ = try await run.value
        #expect(try SQLiteStore(url: url).coverage(for: config.contract).ranges.reduce(0) { $0 + $1.count } == 20_000)
    }

    @Test("Ein Schreibfehler beendet den Lauf; nur Gesichertes zählt, die Lücke wird nachgerechnet")
    func writeFailure() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let config = try EulerCore.Configuration(from: 1, to: 1_000, workers: 1, rangeSize: 100)
        // Das Öffnen legt das Schema an; danach lehnen Trigger die obere Hälfte ab, auch beim Vereinigen.
        let search = try StoredSearch(url: url, configuration: config)
        try manipulate(url, """
            CREATE TRIGGER reject_upper BEFORE INSERT ON ranges WHEN NEW.end_edge >= 501
            BEGIN SELECT RAISE(ABORT, 'Schreibfehler'); END;
            CREATE TRIGGER reject_joined BEFORE UPDATE ON ranges WHEN NEW.end_edge >= 501
            BEGIN SELECT RAISE(ABORT, 'Schreibfehler'); END;
            """)
        let log = SavedLog()
        await #expect(throws: (any Error).self) {
            try await search.run(profileName: "Fehler", addOns: .init(), saving: .init(window: .seconds(60), limit: 1),
                     saved: log.append) { _ in }
        }
        #expect(log.all == [1...100, 101...200, 201...300, 301...400, 401...500])
        let store = try SQLiteStore(url: url)
        #expect(try store.runs().last?.status == .failed)
        try manipulate(url, "DROP TRIGGER reject_upper; DROP TRIGGER reject_joined;")
        let retry = try StoredSearch(url: url, configuration: config)
        #expect(retry.missing == [501...1_000])
        try await retry.run(profileName: "Rest", addOns: .init()) { _ in }
        #expect(try StoredSearch(url: url, configuration: config).missing.isEmpty)
    }
}
