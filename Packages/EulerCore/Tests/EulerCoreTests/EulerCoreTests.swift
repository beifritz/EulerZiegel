 import Testing
 @testable import EulerCore

 @Test func testTripletGeneration() async throws {
		 //	 let result = try await EulerCore.runScan(from: 200, to: 300)
	 let result = EulerCore.runScan(from: 200, to: 300)
	 #expect(!result.isEmpty)
 }
