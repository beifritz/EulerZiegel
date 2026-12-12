import XCTest
import EulerZiegelCore

/// Grundfunktion der fünf Suchwege ohne Add-ons.
final class SearchPathPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirect() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, upperBound: euclidConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: euclidConfiguration.count)
        }
    }

    func testEuclidSidePairs() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianDirect() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianSidePairs() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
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
}
