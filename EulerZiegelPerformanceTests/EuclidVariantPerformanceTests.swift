import XCTest
import EulerZiegelCore

/// Euklid-Optionen ohne Add-ons; Standard (generator=mn) misst `SearchPathPerformanceTests`.
/// Die Erzeugung wirkt in der Vorbereitung, deshalb beide Modi.
final class EuclidVariantPerformanceTests: SearchPerformanceTestCase {
    func testEuclidDirectStep() throws {
        let range = MeasurementRange.upTo150k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, range: range, options: ["generator": "mn-step"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testEuclidDirectBerggren() throws {
        let range = MeasurementRange.upTo150k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .direct, range: range, options: ["generator": "berggren"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testEuclidSidePairsStep() throws {
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, range: range, options: ["generator": "mn-step"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }

    func testEuclidSidePairsBerggren() throws {
        let range = MeasurementRange.upTo600k
        let configuration = try makeConfiguration(algorithm: .euclid, mode: .sidePairs, range: range, options: ["generator": "berggren"])
        measure(metrics: [XCTClockMetric()], options: measureOptions()) {
            runSearch(configuration, range: range)
        }
    }
}
