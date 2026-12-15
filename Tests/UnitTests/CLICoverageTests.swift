import Foundation
import Testing
import EulerZiegelCore

@Suite("CLI-Debug-Coverage")
struct CLICoverageTests {
    @Test("CLI-Profil führt die Core-Suche aus")
    func profileSearch() async throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let profileURL = root.appendingPathComponent("Profiles/CLI-Debug/Coverage.json")
        let options = try CLIOptions.parse(["--profile", profileURL.path])
        let result = try await searchAll(options.configuration)
        // Profil ohne primitiveOnly: Standard nur primitive Ziegel (5 von 10 bis 1000).
        #expect(options.configuration.primitiveOnly)
        #expect(result.bricks.count == 5)
        #expect(result.bricks.contains(try #require(Brick(a: 240, b: 117, c: 44))))
    }
}
