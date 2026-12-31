import EulerZiegelCore
import Foundation
import Testing

/// Unabhängig geprüfte Testreferenz: primitive Ziegel bis 10 Mio. aus Euklid SidePairs,
/// mindestens unabhängig bestätigt, erzeugt mit `eulerziegel --export`.
private let referenceURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("Testreferenz/Euklid-bis-10-Mio.txt")

/// Liest die Testreferenz, prüft ihren Kopf und liefert die Ziegel bis `upper`.
private func referenceBricks(upTo upper: Edge) throws -> [Brick] {
    let text = try String(contentsOf: referenceURL, encoding: .utf8)
    let header = listHeader(text)
    let parsed = try BrickList.parse(text)
    #expect(header["Bereich"] == "1-10000000" && parsed.nonPrimitive == 0)
    let checksum = BrickChecksum(parsed.bricks)
    #expect(header["Prüfsumme"] == "\(checksum.count) \(String(checksum.hash, radix: 16))")
    return parsed.bricks.filter { $0.a <= upper }
}

@Suite("Testreferenz")
struct TestReferenceTests {
    @Test("Datei: Kopf, Prüfsumme und Kontrollwerte des Glossars (704 Ziegel bis 10 Mio., 29 bis 20.000)")
    func file() throws {
        #expect(try referenceBricks(upTo: 10_000_000).count == 704)
        #expect(try referenceBricks(upTo: 20_000).count == 29)
        #expect(try referenceBricks(upTo: 1_000).map(\.a) == [240, 275, 693, 720, 792])
    }

    /// Grenzen so gewählt, dass auch Debug-Builds in wenigen Sekunden fertig sind.
    @Test("Bevorzugte Suchwege treffen die Testreferenz bis 100.000", arguments: [EulerCore.Algorithm.euclid, .gaussian, .divisor])
    func preferredPaths(algorithm: EulerCore.Algorithm) async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 100_000, algorithm: algorithm)
        let found = try await searchAll(configuration).bricks
        let expected = try referenceBricks(upTo: 100_000)
        #expect(BrickChecksum(found) == BrickChecksum(expected))
    }

    @Test("Brute Force direkt ohne Vorfilter trifft die Testreferenz bis 5.000")
    func bruteForce() async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 5_000, algorithm: .bruteForce, mode: .direct)
        #expect(try await searchAll(configuration).bricks == (try referenceBricks(upTo: 5_000)))
    }

    @Test("Ablage: nur mindestens unabhängig bestätigte, lückenlose Ausschnitte")
    func storedReference() async throws {
        let url = temporaryStoreURL()
        defer { removeStore(url) }
        let euclid = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .euclid, rangeSize: 100)
        try await StoredSearch(url: url, configuration: euclid).run(profileName: "Bestand", addOns: .init()) { _ in }
        let store = try SQLiteStore(url: url)
        let series = try #require(try store.series().first)
        #expect(throws: SQLiteStore.TestReferenceError.self) { try store.testReference(series: series, edges: 1...1_000) }

        let gauss = try EulerCore.Configuration(from: 1, to: 1_000, algorithm: .gaussian, rangeSize: 100)
        let check = try StoredCheck(store: store, reference: euclid.contract.series, checker: gauss, within: [1...600])
        try await check.run(profileName: "Prüfung", addOns: .init()) { _ in }
        let reference = try store.testReference(series: series, edges: 1...600)
        #expect(reference.state == .independent && reference.bricks.map(\.a) == [240, 275])
        #expect(reference.checksum == BrickChecksum(reference.bricks) && reference.series == euclid.contract.series)
        #expect(throws: SQLiteStore.TestReferenceError.self) { try store.testReference(series: series, edges: 1...700) }
        #expect(throws: SQLiteStore.TestReferenceError.self) { try store.testReference(series: series, edges: 1...1_200) }

        let text = BrickList.format(reference, origin: "Test")
        #expect(listHeader(text)["Stufe"] == "independent")
        #expect(try BrickList.parse(text).bricks == reference.bricks)
    }
}

/// Kopfangaben einer Liste aus Kommentarzeilen der Form `# Schlüssel: Wert`.
/// - Parameter text: Inhalt der Datei.
/// - Returns: Wert je Schlüssel; bei Wiederholung gilt der letzte.
private func listHeader(_ text: String) -> [String: String] {
    var values: [String: String] = [:]
    for line in text.split(separator: "\n") where line.hasPrefix("#") {
        let parts = line.dropFirst().split(separator: ":", maxSplits: 1)
        guard parts.count == 2 else { continue }
        values[parts[0].trimmingCharacters(in: .whitespaces)] = parts[1].trimmingCharacters(in: .whitespaces)
    }
    return values
}
