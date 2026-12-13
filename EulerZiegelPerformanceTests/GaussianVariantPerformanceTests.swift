import XCTest
import EulerZiegelCore

/// Gauß-Optionen ohne Add-ons; Standard (masks=half, factors=sieve) misst `SearchPathPerformanceTests`.
final class GaussianVariantPerformanceTests: SearchPerformanceTestCase {
    private func makeGaussianConfiguration(mode: BrickSearchMode, options: BrickSearchOptions) throws -> BrickSearchConfiguration {
        try makeConfiguration(algorithm: .gaussian, mode: mode, upperBound: sidePairsConfiguration.upper, options: options)
    }

    func testGaussianDirectAllMasks() throws {
        let configuration = try makeGaussianConfiguration(mode: .direct, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianDirectTrialFactors() throws {
        let configuration = try makeGaussianConfiguration(mode: .direct, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianSidePairsAllMasks() throws {
        let configuration = try makeGaussianConfiguration(mode: .sidePairs, options: ["masks": "all"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianSidePairsTrialFactors() throws {
        let configuration = try makeGaussianConfiguration(mode: .sidePairs, options: ["factors": "trial"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }
}
