import XCTest
@testable import EulerZiegel

final class EulerZiegelTests: XCTestCase {

    // MARK: - GCD Tests

    func testGCDPositive() {
        XCTAssertEqual(gcd(48, 18), 6)
    }

    func testGCDWithZero() {
        XCTAssertEqual(gcd(7, 0), 7)
        XCTAssertEqual(gcd(0, 7), 7)
    }

    func testGCDNegative() {
        XCTAssertEqual(gcd(-12, -18), 6)
    }

    // MARK: - Edge Hypotenuse Operator Tests

    func testEdgeHypotenuseOperatorsWithValidTriple() {
        let a = 3
        let b = 4
        if let edge = (a ± b) {
            XCTAssertEqual(edge.length, 5)
            XCTAssertTrue(a △ b)
        } else {
            XCTFail("Expected non-nil Edge for (3 ± 4)")
        }
    }

    func testEdgeHypotenuseOperatorsWithInvalidTriple() {
        let a = 2
        let b = 2
        XCTAssertNil((a ± b))
        XCTAssertFalse(a △ b)
    }

    // MARK: - Triplet Initializer Tests

    func testTripletInitializerWithThreeSides() {
        if let triplet = Triplet(3, 4, 5) {
            XCTAssertTrue(triplet.isPrimitive)
        } else {
            XCTFail("Triplet(3,4,5) should not be nil")
        }
    }

    func testTripletInitializerWithTwoEdges() {
        let c = Edge(length: 5)
        let d = Edge(length: 12)
        if let triplet = Triplet(c, d) {
            XCTAssertEqual(triplet.hypotenuse.length, 13, accuracy: 1e-8)
        } else {
            XCTFail("Triplet(Edge(5), Edge(12)) should not be nil")
        }
    }

    // MARK: - Quake Fast Inverse Square Root Tests

    func testInvSqrtAndQrsqrtAccuracy() {
        let testValues: [Float] = [0.5, 1.0, 2.0, 10.0, 123.456]
        let tolerance: Float = 1e-3

        for x in testValues {
            let invSqrtResult = InvSqrt(x)
            let qRsqrtResult = Q_rsqrt(x)
            let expected = 1.0 / sqrtf(x)

            XCTAssertEqual(invSqrtResult, expected, accuracy: tolerance, "InvSqrt(\(x)) differs from 1/sqrtf(\(x))")
            XCTAssertEqual(qRsqrtResult, expected, accuracy: tolerance, "Q_rsqrt(\(x)) differs from 1/sqrtf(\(x))")
        }
    }
}
