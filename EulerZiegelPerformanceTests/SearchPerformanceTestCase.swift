import Foundation
import XCTest
import EulerZiegelCore

/// Gemeinsame Grenzen und Messablauf der Performance-Tests; enthält selbst keine Tests.
class SearchPerformanceTestCase: XCTestCase {
    let euclidConfiguration: (upper: Int, count: Int) = (300_000, 5_268)
    let bruteForceConfiguration: (upper: Int, count: Int) = (30_000, 492)
    let sidePairsConfiguration: (upper: Int, count: Int) = (600_000, 10_655)

    /// Alle Add-ons an, mit eigenem Fortschritt je Iteration.
    func fullAddOns(_ configuration: BrickSearchConfiguration, filterStatistics: Bool = false) -> BrickSearchAddOns {
        BrickSearchAddOns(enabled: true, cancellation: true, progress: BrickSearchProgress(configuration: configuration),
                          tripletCount: true, sidePairCapacity: 4, filterStatistics: filterStatistics)
    }

    func makeConfiguration(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode, upperBound: Int, options: BrickSearchOptions = [:]) throws -> BrickSearchConfiguration {
        try BrickSearchConfiguration(
            from: 1, to: upperBound, algorithm: algorithm, mode: mode, options: options,
            workers: 1, rangeSize: upperBound
        )
    }

    func measureOptions() -> XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 10
        options.invocationOptions = [.manuallyStart, .manuallyStop]
        return options
    }

    func runSearch(_ configuration: BrickSearchConfiguration, expectedCount: Int, addOns: BrickSearchAddOns = .init()) {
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
