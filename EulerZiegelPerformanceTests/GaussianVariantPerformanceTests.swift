import XCTest
@_spi(Experiments) import EulerZiegelCore

/// Gauß-Varianten ohne Add-ons; Standard (halbe Masken, Sieb) misst `SearchPathPerformanceTests`.
final class GaussianVariantPerformanceTests: SearchPerformanceTestCase {
    private func measureGaussian(mode: BrickSearchMode, variant: GaussianVariant) throws {
        var configuration = try makeConfiguration(algorithm: .gaussian, mode: mode, upperBound: sidePairsConfiguration.upper)
        configuration.gaussianVariant = variant
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testGaussianDirectAllMasks() throws {
        try measureGaussian(mode: .direct, variant: GaussianVariant(halvesMasks: false))
    }

    func testGaussianDirectTrialFactors() throws {
        try measureGaussian(mode: .direct, variant: GaussianVariant(usesSieve: false))
    }

    func testGaussianSidePairsAllMasks() throws {
        try measureGaussian(mode: .sidePairs, variant: GaussianVariant(halvesMasks: false))
    }

    func testGaussianSidePairsTrialFactors() throws {
        try measureGaussian(mode: .sidePairs, variant: GaussianVariant(usesSieve: false))
    }
}
