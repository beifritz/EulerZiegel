import XCTest
import EulerZiegelCore

/// Suchwege mit allen Add-ons; gleiche Grenzen wie die Grundfunktion.
final class AddOnPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirectAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, upperBound: euclidConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: euclidConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testEuclidSidePairsAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testGaussianDirectAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testGaussianSidePairsAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, upperBound: sidePairsConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testBruteForceDirectAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, upperBound: bruteForceConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: bruteForceConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testBruteForceSidePairsAddOns() throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, upperBound: bruteForceConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: bruteForceConfiguration.count, addOns: fullAddOns(configuration))
        }
    }

    func testBruteForceSidePairsFilterStatistics() throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, upperBound: bruteForceConfiguration.upper)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: bruteForceConfiguration.count, addOns: fullAddOns(configuration, filterStatistics: true))
        }
    }
}
