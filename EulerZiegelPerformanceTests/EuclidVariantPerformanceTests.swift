import XCTest
import EulerZiegelCore

/// Euklid-Optionen ohne Add-ons; Standard (generator=mn) misst `SearchPathPerformanceTests`.
/// Die Erzeugung wirkt in der Vorbereitung, deshalb beide Modi.
final class EuclidVariantPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirectStep() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, upperBound: euclidConfiguration.upper, options: ["generator": "mn-step"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: euclidConfiguration.count)
        }
    }

    func testEuclidDirectBerggren() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, upperBound: euclidConfiguration.upper, options: ["generator": "berggren"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: euclidConfiguration.count)
        }
    }

    func testEuclidSidePairsStep() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, upperBound: sidePairsConfiguration.upper, options: ["generator": "mn-step"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }

    func testEuclidSidePairsBerggren() throws {
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, upperBound: sidePairsConfiguration.upper, options: ["generator": "berggren"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, expectedCount: sidePairsConfiguration.count)
        }
    }
}
