import XCTest
import EulerZiegelCore

/// Gauß-Optionen ohne Add-ons; Standard (masks=half, factors=sieve) misst `SearchPathPerformanceTests`.
final class GaussianVariantPerformanceTests: SearchPerformanceTestCase {
    /// Gemeinsamer Messbereich der Gauß-Varianten, gleich dem Standard in `SearchPathPerformanceTests`.
    private let range = MeasurementRange.upTo600k

    func testGaussianDirectAllMasks() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianDirectTrialFactors() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .direct, range: range, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairsAllMasks() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testGaussianSidePairsTrialFactors() throws {
        let configuration = try makeConfiguration(algorithm: .gaussian, mode: .sidePairs, range: range, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
