import XCTest
import EulerZiegelCore

/// Gauß-Optionen ohne Add-ons; Standard (masks=half, factors=sieve) misst `SearchPathPerformanceTests`.
final class GaussianVariantPerformanceTests: SearchPerformanceTestCase {
    func testGaussianDirectAllMasks() throws {
        let range = MeasurementRange.upTo400k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianDirectTrialFactors() throws {
        let range = MeasurementRange.upTo300k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairsAllMasks() throws {
        let range = MeasurementRange.upTo300k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairsTrialFactors() throws {
        let range = MeasurementRange.upTo300k
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
