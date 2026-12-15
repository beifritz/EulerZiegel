import XCTest
import EulerZiegelCore

/// Suchwege mit allen Add-ons; gleiche Grenzen wie die Grundfunktion.
final class AddOnPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirectAddOns() throws {
        let range = MeasurementRange.upTo150k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testEuclidSidePairsAddOns() throws {
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testGaussianDirectAddOns() throws {
        let range = MeasurementRange.upTo500k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testGaussianSidePairsAddOns() throws {
        let range = MeasurementRange.upTo400k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testGaussianDirectFilterStatistics() throws {
        let range = MeasurementRange.upTo500k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration, filterStatistics: true))
        }
    }

    func testGaussianSidePairsFilterStatistics() throws {
        let range = MeasurementRange.upTo400k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration, filterStatistics: true))
        }
    }

    func testBruteForceDirectAddOns() throws {
        let range = MeasurementRange.upTo15k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testBruteForceSidePairsAddOns() throws {
        let range = MeasurementRange.upTo20k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration))
        }
    }

    func testBruteForceDirectFilterStatistics() throws {
        let range = MeasurementRange.upTo10k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .direct, range: range,
                                                  options: ["parity": "on", "residues": "on"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration, filterStatistics: true))
        }
    }

    func testBruteForceSidePairsFilterStatistics() throws {
        let range = MeasurementRange.upTo10k
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: .sidePairs, range: range)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range, addOns: fullAddOns(configuration, filterStatistics: true))
        }
    }
}
