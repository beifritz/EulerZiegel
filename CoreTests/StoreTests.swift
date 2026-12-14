import Foundation
import Testing
@testable import EulerZiegelCore

/// Temporäre Datei, die nach dem Test entfernt wird.
private func temporaryStoreURL() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("euler-store-\(UUID().uuidString).json")
}

@Suite("Abdeckung und Fortsetzbarkeit")
struct CoverageTests {
    @Test("Lücken bei leerem, unregelmäßigem und überstehendem Bestand")
    func missing() throws {
        #expect(BrickSearchCoverage().missing(in: 1...100) == [1...100])
        let coverage = try BrickSearchCoverage([301...375, 120...199, 1...43, 501...600])
        #expect(coverage.ranges == [1...43, 120...199, 301...375, 501...600])
        #expect(coverage.missing(in: 44...500) == [44...119, 200...300, 376...500])
        #expect(coverage.missing(in: 1...1_000) == [44...119, 200...300, 376...500, 601...1_000])
        #expect(coverage.missing(in: 130...140).isEmpty)
        #expect(coverage.missing(in: 150...250) == [200...250])
    }

    @Test("Überlappende Bereiche werden abgelehnt, angrenzende angenommen")
    func overlap() throws {
        var coverage = try BrickSearchCoverage([1...100, 101...200])
        #expect(throws: BrickSearchStoreError.overlappingRange(150...250)) { try coverage.insert(150...250) }
        #expect(throws: BrickSearchStoreError.overlappingRange(50...50)) { try coverage.insert(50...50) }
        try coverage.insert(201...300)
        #expect(coverage.missing(in: 1...300).isEmpty)
    }

    @Test("Fortsetzbar bei gleichem Suchweg, Optionen und Untergrenze; Obergrenze darf wachsen")
    func canContinue() throws {
        let base = try BrickSearchConfiguration(from: 1, to: 1_000).contract
        #expect(try BrickSearchConfiguration(from: 1, to: 5_000).contract.canContinue(base))
        #expect(try !BrickSearchConfiguration(from: 2, to: 1_000).contract.canContinue(base))
        #expect(try !BrickSearchConfiguration(from: 1, to: 1_000, options: ["generator": "berggren"]).contract.canContinue(base))
        #expect(try !BrickSearchConfiguration(from: 1, to: 1_000, mode: .direct).contract.canContinue(base))
        #expect(base.series == "euclid/side-pairs generator=mn ab 1")
    }

    @Test("Fehlende Bereiche werden zur Auswahl")
    func remaining() throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 50)
        let coverage = try BrickSearchCoverage([1...300, 501...700])
        let remaining = try #require(try configuration.remaining(after: coverage))
        #expect(remaining.selection == [301...500, 701...1_000])
        #expect(remaining.contract == configuration.contract)
        #expect(remaining.rangeSize == 50)
        #expect(try configuration.remaining(after: BrickSearchCoverage([1...1_000])) == nil)
    }
}

@Suite("Ergebnisablage als Datei")
struct StoreFileTests {
    /// Alle Suchwege mit Standardoptionen; die direkte Brute Force mit kleinerer Grenze.
    static let paths = BrickSearchPath.all

    @Test("Teillauf und Fortsetzung ergeben die primitiven Ziegel des Gesamtlaufs", arguments: paths)
    func resume(path: BrickSearchPath) async throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let upper = path.algorithm == .bruteForce && path.mode == .direct ? 700 : 1_000
        let full = try BrickSearchConfiguration(from: 44, to: upper, algorithm: path.algorithm, mode: path.mode, rangeSize: 37)

        // Lauf 1 deckt nur einen Teil ab, wie nach einem Abbruch.
        let partial = try BrickSearchConfiguration(from: 44, to: upper, algorithm: path.algorithm, mode: path.mode,
                                                   rangeSize: 37, selection: [200...300, 500...600])
        var first = try StoredSearch(url: url, configuration: partial)
        #expect(first.missing == [200...300, 500...600])
        let firstRun = try #require(try await first.run(profileName: "Teil", addOns: .init()) { _ in })
        #expect(firstRun.status == .finished)

        var second = try StoredSearch(url: url, configuration: full)
        #expect(second.coverage.ranges.count == 6)
        #expect(second.missing == [44...199, 301...499, 601...upper])
        var delivered: [ClosedRange<Edge>] = []
        let secondRun = try #require(try await second.run(profileName: "Rest", addOns: .init()) { delivered.append($0.edges) })
        #expect(delivered.allSatisfy { range in second.missing.contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } })

        let reopened = try BrickStoreFile(url: url)
        #expect(try reopened.coverage(for: full.contract).missing(in: full.edges).isEmpty)
        let expected = try await searchAll(full).bricks.filter(\.isPrimitive)
        #expect(reopened.bricks == expected)
        #expect(reopened.bricks.contains { $0.a == 240 && $0.b == 117 && $0.c == 44 })
        let content = try #require(reopened.content)
        #expect(content.runs.map(\.id) == [firstRun.id, secondRun.id])
        #expect(content.runs.map(\.status) == [.finished, .finished])
        #expect(content.runs.map(\.profileName) == ["Teil", "Rest"])
        let firstRanges = content.ranges.filter { $0.run == firstRun.id }.map { $0.start...$0.end }
        #expect(firstRanges.allSatisfy { range in [200...300, 500...600].contains { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound } })
        #expect(try StoredSearch(url: url, configuration: full).remaining == nil)
    }

    @Test("Größere Obergrenze ergänzt nur neue Bereiche; anderer Vertrag wird abgelehnt")
    func extendAndReject() async throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }
        var small = try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 1, to: 500, rangeSize: 100))
        try await small.run(profileName: "klein", addOns: .init()) { _ in }
        let large = try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 100))
        #expect(large.missing == [501...1_000])
        #expect(throws: BrickSearchStoreError.self) {
            try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 1, to: 1_000, options: ["generator": "berggren"]))
        }
        #expect(throws: BrickSearchStoreError.self) {
            try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 2, to: 1_000))
        }
    }

    @Test("Abbruch schließt den Lauf mit Status cancelled; Bereiche bleiben erhalten")
    func cancellation() async throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }
        var stored = try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 100))
        var count = 0
        await #expect(throws: CancellationError.self) {
            try await stored.run(profileName: "Abbruch", addOns: .init()) { _ in
                count += 1
                if count == 3 { throw CancellationError() }
            }
        }
        let reopened = try BrickStoreFile(url: url)
        #expect(reopened.content?.runs.map(\.status) == [.cancelled])
        #expect(reopened.content?.ranges.count == 3)
        #expect(try StoredSearch(url: url, configuration: BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 100)).missing.count >= 1)
    }

    @Test("Widersprüchliche Dateien werden abgelehnt", arguments: [
        // Überlappende Bereiche.
        #"{"series":"S","runs":[RUN],"ranges":[{"start":1,"end":100,"run":"ID","bricks":[]},{"start":50,"end":150,"run":"ID","bricks":[]}]}"#,
        // Ziegel außerhalb des Bereichs.
        #"{"series":"S","runs":[RUN],"ranges":[{"start":1,"end":100,"run":"ID","bricks":[[240,117,44]]}]}"#,
        // Skalierter Ziegel.
        #"{"series":"S","runs":[RUN],"ranges":[{"start":401,"end":500,"run":"ID","bricks":[[480,234,88]]}]}"#,
        // Unbekannter Lauf.
        #"{"series":"S","runs":[RUN],"ranges":[{"start":1,"end":100,"run":"00000000-0000-0000-0000-000000000000","bricks":[]}]}"#
    ])
    func rejectsInconsistentFiles(template: String) throws {
        let url = temporaryStoreURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let contract = try BrickSearchConfiguration(from: 1, to: 1_000).contract
        let run = BrickSearchRun(profileName: "x", contract: contract, startedAt: Date(timeIntervalSince1970: 0))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let runJSON = try #require(String(data: encoder.encode(run), encoding: .utf8))
        let json = template.replacingOccurrences(of: "\"S\"", with: "\"\(contract.series)\"")
            .replacingOccurrences(of: "RUN", with: runJSON)
            .replacingOccurrences(of: "\"ID\"", with: "\"\(run.id.uuidString)\"")
        try Data(json.utf8).write(to: url)
        #expect(throws: (any Error).self) { try BrickStoreFile(url: url) }
    }

    @Test("CLI: --store liest den Pfad und lehnt eine Bereichsauswahl ab")
    func cliStore() throws {
        let options = try CLIOptions.parse(["--end", "500", "--store", "/tmp/x.json"])
        #expect(options.storePath == "/tmp/x.json")
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--end", "500", "--ranges", "1-10", "--store", "/tmp/x.json"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--store", "a.json", "--store", "b.json"]) }
    }
}
