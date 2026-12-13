import XCTest
import EulerZiegelCore

/// Grundfunktion der fünf Suchwege ohne Add-ons.
final class SearchPathPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirect() throws {
        let range = MeasurementRange.upTo300k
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
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairs() throws {
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testBruteForceDirect() throws {
        let range = MeasurementRange.upTo30k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testBruteForceSidePairs() throws {
        let range = MeasurementRange.upTo30k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
