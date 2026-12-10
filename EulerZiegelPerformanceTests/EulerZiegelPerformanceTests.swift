import Foundation
import XCTest
import EulerZiegelCore

final class EulerZiegelPerformanceTests: XCTestCase {
    private let euclidConfiguration: (upper: Int, count: Int) = (300_000, 5_268)
    private let bruteForceConfiguration: (upper: Int, count: Int) = (20_000, 320)

    func testEuclidDirect() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, upperBound: euclidConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: euclidConfiguration.count)
        }
    }

    func testEuclidSidePairs() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, upperBound: 600_000)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: 10_655)
        }
    }

    func testGaussianSidePairs() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, upperBound: 600_000)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: 10_655)
        }
    }

    func testBruteForceDirect() throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, upperBound: bruteForceConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: bruteForceConfiguration.count)
        }
    }

    func testBruteForceSidePairs() throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, upperBound: bruteForceConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: bruteForceConfiguration.count)
        }
    }

    private func makeConfiguration(algorithm: BrickSearchAlgorithm, mode: BrickSearchMode, upperBound: Int) throws -> BrickSearchConfiguration {
        try BrickSearchConfiguration(
            from: 1, to: upperBound, algorithm: algorithm, mode: mode,
            workers: 1, rangeSize: upperBound
        )
    }

    private func measureOptions() -> XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 10
        options.invocationOptions = [.manuallyStart, .manuallyStop]
        return options
    }

    private func runSearch(_ configuration: BrickSearchConfiguration, expectedCount: Int) {
        let completion = XCTestExpectation(description: "Suchlauf abgeschlossen")
        let result = SearchResult()
        startMeasuring()
        let task = Task.detached(priority: .userInitiated) {
            do {
                var count = 0
                for try await batch in EulerCore.batches(configuration) {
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
