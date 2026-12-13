import XCTest
@_spi(Experiments) import EulerZiegelCore

/// Gauß-Varianten ohne Add-ons; Standard (halbe Masken, Sieb) misst `SearchPathPerformanceTests`.
final class GaussianVariantPerformanceTests: SearchPerformanceTestCase {
    private func makeGaussianConfiguration(mode: BrickSearchMode, variant: GaussianVariant) throws -> BrickSearchConfiguration {
        var configuration = try makeConfiguration(algorithm: .gaussian, mode: mode, upperBound: sidePairsConfiguration.upper)
        configuration.gaussianVariant = variant
        return configuration
    }

    func testGaussianDirectAllMasks() throws {
        let configuration = try makeGaussianConfiguration(mode: .direct, variant: GaussianVariant(halvesMasks: false))
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianDirectTrialFactors() throws {
        let configuration = try makeGaussianConfiguration(mode: .direct, variant: GaussianVariant(usesSieve: false))
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianSidePairsAllMasks() throws {
        let configuration = try makeGaussianConfiguration(mode: .sidePairs, variant: GaussianVariant(halvesMasks: false))
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianSidePairsTrialFactors() throws {
        let configuration = try makeGaussianConfiguration(mode: .sidePairs, variant: GaussianVariant(usesSieve: false))
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }
}
