import Foundation
import Testing
@testable import EulerZiegelCore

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
            continuation?.resume(returning: [Brick(a: 240, b: 117, c: 44)])
        }
    }

    func markCancelled() { cancelled = true }
}

@Suite("GUI-Suchlebenszyklus")
@MainActor
struct ScanLifecycleTests {
    private func waitForStart(_ gate: SearchGate, key: Int) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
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
                try await gate.run(profile.end)
            } onCancel: {
                Task { await gate.markCancelled() }
            }
        }
        model.endText = "240"
        model.scan()
        let oldTask = model.scanTask
        try await waitForStart(gate, key: 240)
        model.stop()
        #expect(!model.isScanning)
        #expect(model.resultDescription == "Abgebrochen")
        model.stop()

        model.endText = "480"
        model.scan()
        let newTask = model.scanTask
        try await waitForStart(gate, key: 480)
        await gate.finish(240, failure: oldFails)
        await oldTask?.value
        #expect(model.isScanning)
        #expect(model.brickCount == 0)
        #expect(model.errorMessage == nil)
        #expect(model.resultDescription.contains("480"))

        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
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

    @Test("Tabelle entspricht der Referenz und sortiert jede Kante numerisch")
    func tableSorting() async {
        let model = ScanViewModel()
        model.endText = "1000"
        model.scan()
        await model.scanTask?.value
        let expected = BruteForceBrickScanner.scan(from: 1, to: 1000, filters: [])
        #expect(model.rows.map(\.brick) == expected)
        #expect(model.brickCount == 10)
        let ids = Set(model.rows.map(\.id))
        for key in [\BrickRow.a, \BrickRow.b, \BrickRow.c] {
            for order in [SortOrder.forward, .reverse] {
                model.sortOrder = [KeyPathComparator(key, order: order)]
                let values = model.rows.map { $0[keyPath: key] }
                #expect(values == (order == .forward ? values.sorted() : values.sorted(by: >)))
                #expect(Set(model.rows.map(\.id)) == ids)
                #expect(model.brickCount == 10)
            }
        }
        let savedOrder = model.sortOrder
        model.endText = "240"
        model.scan()
        #expect(model.rows.isEmpty)
        await model.scanTask?.value
        #expect(model.rows.map(\.brick) == [Brick(a: 240, b: 117, c: 44)])
        #expect(model.sortOrder == savedOrder)
        model.endText = "3"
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
        model.endText = String(EulerCore.maximumEdge + 1)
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

    @Test("Beide Verfahren verwenden den asynchronen Core",
          arguments: [BrickSearchAlgorithm.euclid, .bruteForce])
    func knownBrick(strategy: BrickSearchAlgorithm) async {
        let model = ScanViewModel()
        model.algorithm = strategy
        model.endText = "240"
        model.scan()
        await model.scanTask?.value
        #expect(model.brickCount == 1)
        #expect(!model.isScanning)
        #expect(model.errorMessage == nil)
    }
}
