import Foundation
import XCTest
import EulerZiegelCore

/// Gemeinsamer Messablauf der Performance-Tests; Bereiche aus `MeasurementRange`, enthält selbst keine Tests.
class SearchPerformanceTestCase: XCTestCase {
    /// Alle Add-ons außer Signposts an, mit eigenem Fortschritt je Iteration.
    func fullAddOns(_ configuration: BrickSearch.Configuration, filterStatistics: Bool = false) -> BrickSearch.AddOns {
        BrickSearch.AddOns(enabled: true, cancellation: true, progress: BrickSearch.Progress(configuration: configuration),
                          tripletCount: true, sidePairCapacity: 4, filterStatistics: filterStatistics)
    }

    /// Ein Worker, ein einziger Bereich `1…range.upper`.
    func makeConfiguration(algorithm: BrickSearch.Algorithm, mode: BrickSearch.Mode, range: MeasurementRange, options: BrickSearch.Options = [:]) throws -> BrickSearch.Configuration {
        try BrickSearch.Configuration(
            from: 1, to: range.upper, algorithm: algorithm, mode: mode, options: options,
            workers: 1, rangeSize: range.upper
        )
    }

    func measureOptions() -> XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 10
        options.invocationOptions = [.manuallyStart, .manuallyStop]
        return options
    }

    /// Misst einen Suchlauf und prüft die Ziegelzahl des Bereichs.
    func runSearch(_ configuration: BrickSearch.Configuration, range: MeasurementRange, addOns: BrickSearch.AddOns = .init()) {
        let expectedCount = range.bricks
        let completion = XCTestExpectation(description: "Suchlauf abgeschlossen")
        let result = SearchResult()
        startMeasuring()
        let task = Task.detached(priority: .userInitiated) {
            do {
                var count = 0
                for try await batch in EulerCore.batches(configuration, addOns: addOns) {
                    count += batch.bricks.count
                }
                result.store(.success(count))
            } catch {
                result.store(.failure(error))
            }
            completion.fulfill()
        }
        let completed = XCTWaiter.wait(for: [completion], timeout: 30) == .completed
        stopMeasuring()
        guard completed else {
            task.cancel()
            XCTFail("Suchlauf nach 30 Sekunden nicht abgeschlossen")
            return
        }
        switch result.load() {
        case .success(let count): XCTAssertEqual(count, expectedCount)
        case .failure(let error): XCTFail("Suchlauf fehlgeschlagen: \(error)")
        case nil: XCTFail("Suchlauf ohne Ergebnis beendet")
        }
    }
}

/// Überträgt das Ergebnis der asynchronen Suche an den synchronen XCTest-Messblock.
private final class SearchResult: @unchecked Sendable {
    private let lock = NSLock()
    private var result: Result<Int, Error>?

    func store(_ result: Result<Int, Error>) {
        lock.lock()
        defer { lock.unlock() }
        self.result = result
    }

    func load() -> Result<Int, Error>? {
        lock.lock()
        defer { lock.unlock() }
        return result
    }
}
