import XCTest
import EulerZiegelCore

/// Brute-Force-Filter ohne Add-ons; Standard (parity=off, residues=off) misst
/// `SearchPathPerformanceTests` mit denselben Bereichen.
final class BruteForceVariantPerformanceTests: SearchPerformanceTestCase {
    func testBruteForceDirectParity() throws {
        try measureVariant(mode: .direct, range: .upTo15k, options: ["parity": "on"])
    }

    func testBruteForceDirectResidues() throws {
        try measureVariant(mode: .direct, range: .upTo15k, options: ["residues": "on"])
    }

    func testBruteForceDirectParityResidues() throws {
        try measureVariant(mode: .direct, range: .upTo15k, options: ["parity": "on", "residues": "on"])
    }

    func testBruteForceSidePairsParity() throws {
        try measureVariant(mode: .sidePairs, range: .upTo20k, options: ["parity": "on"])
    }

    func testBruteForceSidePairsResidues() throws {
        try measureVariant(mode: .sidePairs, range: .upTo20k, options: ["residues": "on"])
    }

    func testBruteForceSidePairsParityResidues() throws {
        try measureVariant(mode: .sidePairs, range: .upTo20k, options: ["parity": "on", "residues": "on"])
    }

    /// Misst eine Filterkombination im angegebenen Modus.
    private func measureVariant(mode: BrickSearch.Mode, range: MeasurementRange, options: BrickSearch.Options) throws {
        let configuration = try makeConfiguration(algorithm: .bruteForce, mode: mode, range: range, options: options)
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
