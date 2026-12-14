import XCTest
import EulerZiegelCore

/// Grundfunktion der sechs Suchwege ohne Add-ons, Standardoptionen.
final class SearchPathPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirect() throws {
        let range = MeasurementRange.upTo150k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testEuclidSidePairs() throws {
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianDirect() throws {
        let range = MeasurementRange.upTo500k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairs() throws {
        let range = MeasurementRange.upTo400k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testBruteForceDirect() throws {
        let range = MeasurementRange.upTo15k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testBruteForceSidePairs() throws {
        let range = MeasurementRange.upTo20k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
