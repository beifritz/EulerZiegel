import Testing
@testable import EulerCore

@Test func testTripletGeneration() async throws {
	let result = try await EulerCore.generateTriplets(upTo: 100)
	#expect(!result.isEmpty)
}
