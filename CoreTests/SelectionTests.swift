import Foundation
import Testing
@testable import EulerZiegelCore

/// Bereichsauswahl: gewählte Bereiche größter Kanten bei fester globaler Untergrenze.
@Suite("Bereichsauswahl")
struct SelectionTests {
    /// Ein Fall: globale Grenzen, Auswahl und Suchweg mit Optionen.
    struct Case: CustomTestStringConvertible, Sendable {
        let path: BrickSearchPath
        let options: BrickSearchOptions
        let edges: ClosedRange<Edge>
        let selection: [ClosedRange<Edge>]

        var testDescription: String {
            "\(path.id) \(options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")) \(edges) \(selection)"
        }
    }

    /// Alle Suchwege mit allen Optionskombinationen, je mit Untergrenze 1 und 44.
    static let cases: [Case] = BrickSearchPath.all.flatMap { path in
        // Die direkte Brute Force wächst kubisch; ein kleinerer Bereich hält die Testlaufzeit gering.
        let upper = path.algorithm == .bruteForce && path.mode == .direct ? 700 : 1_000
        return SearchHookTests.optionCombinations(path.options).flatMap { options in
            [Case(path: path, options: options, edges: 1...upper, selection: [201...300, 601...upper]),
             Case(path: path, options: options, edges: 44...upper, selection: [44...119, 200...300, 376...500])]
        }
    }

    @Test("Auswahl liefert genau die Ziegel des Gesamtlaufs in diesen Bereichen", arguments: cases)
    func selectionMatchesFullRun(_ test: Case) async throws {
        let full = try BrickSearchConfiguration(from: test.edges.lowerBound, to: test.edges.upperBound,
                                                algorithm: test.path.algorithm, mode: test.path.mode, options: test.options)
        let selected = try BrickSearchConfiguration(from: test.edges.lowerBound, to: test.edges.upperBound,
                                                    algorithm: test.path.algorithm, mode: test.path.mode, options: test.options,
                                                    rangeSize: 37, selection: test.selection)
        #expect(selected.isPartial)
        #expect(selected.contract == full.contract)

        var bricks: [Brick] = []
        var batchRanges: [ClosedRange<Edge>] = []
        for try await batch in EulerCore.batches(selected) {
            #expect(batch.bricks.allSatisfy { batch.edges.contains($0.a) })
            bricks += batch.bricks
            batchRanges.append(batch.edges)
        }
        #expect(batchRanges.sorted { $0.lowerBound < $1.lowerBound } == Array(selected.workRanges))
        #expect(batchRanges.count == selected.workRangeCount)

        let expected = try await searchAll(full).bricks.filter { brick in test.selection.contains { $0.contains(brick.a) } }
        #expect(bricks.sorted() == expected)
        // Kleinste Kante 44 liegt unter der Auswahl 200...300; die globale Untergrenze bleibt maßgeblich.
        #expect(bricks.contains { $0.a == 240 && $0.b == 117 && $0.c == 44 })
    }

    @Test("Arbeitsbereiche beginnen an jeder Auswahlgrenze")
    func workRanges() throws {
        let configuration = try BrickSearchConfiguration(from: 1, to: 1_000, rangeSize: 40, selection: [10...99, 100...100, 901...1_000])
        #expect(Array(configuration.workRanges) == [10...49, 50...89, 90...99, 100...100, 901...940, 941...980, 981...1_000])
        #expect(configuration.workRangeCount == 7)
        #expect(BrickSearchProgress(configuration: configuration).snapshot().totalRanges == 7)
    }

    @Test("Ohne Auswahl gilt der gesamte Bereich")
    func defaultSelection() throws {
        let configuration = try BrickSearchConfiguration(from: 5, to: 250, rangeSize: 100)
        #expect(configuration.selection == [5...250])
        #expect(!configuration.isPartial)
        #expect(Array(configuration.workRanges) == [5...104, 105...204, 205...250])
        #expect(try BrickSearchConfiguration(from: 5, to: 250, selection: [5...250]).isPartial == false)
    }

    @Test("Ungültige Auswahl wird abgelehnt", arguments: [
        [], [0...10], [1...1_001], [300...400, 100...200], [100...200, 200...300]
    ] as [[ClosedRange<Edge>]])
    func invalidSelection(_ selection: [ClosedRange<Edge>]) {
        #expect(throws: BrickSearchError.invalidSelection) {
            try BrickSearchConfiguration(from: 1, to: 1_000, selection: selection)
        }
    }
}

@Suite("Bereichsauswahl in Profil und CLI")
struct SelectionProfileTests {
    @Test("Profil speichert und liest die Auswahl")
    func roundTrip() throws {
        var profile = RunProfile(name: "Auswahl", start: 1, end: 1_000)
        profile.run.ranges = [.init(start: 201, end: 300), .init(start: 801, end: 1_000)]
        let decoded = try RunProfileStore.decode(RunProfileStore.encode(profile))
        #expect(decoded == profile)
        #expect(try decoded.configuration().selection == [201...300, 801...1_000])
        #expect(decoded.run.selectionText == "201...300, 801...1.000" || decoded.run.selectionText == "201...300, 801...1,000")

        let whole = try RunProfileStore.decode(RunProfileStore.encode(RunProfile(name: "Ganz")))
        #expect(whole.run.ranges == nil)
        #expect(whole.run.selectionText == nil)
    }

    @Test("Unbekannte Felder und ungültige Bereiche im Profil werden abgelehnt", arguments: [
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":10,"step":2}]}}"#,
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":50,"end":10}]}}"#,
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[]}}"#
    ])
    func invalidProfile(_ json: String) {
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(json.utf8)) }
    }

    @Test("CLI: --start/--end wählen die größte Kante, --ranges mehrere Bereiche, --min-edge die kleinste Kante")
    func cliRanges() throws {
        let options = try CLIOptions.parse(["--ranges", "201-300, 500,801-1000"])
        #expect(options.configuration.selection == [201...300, 500...500, 801...1_000])
        #expect(options.configuration.edges == 1...1_000)
        let span = try CLIOptions.parse(["--start", "1000", "--end", "2000"])
        #expect(span.configuration.selection == [1_000...2_000])
        #expect(span.configuration.contract.lowerEdge == 1)
        let minimum = try CLIOptions.parse(["--start", "1000", "--end", "2000", "--min-edge", "200"])
        #expect(minimum.configuration.edges == 200...2_000)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--start", "100", "--end", "2000", "--min-edge", "200"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--end", "2000", "--ranges", "1000-2000"]) }
    }

    @Test("--start 1000 findet auch Ziegel mit kleineren Kanten b und c")
    func smallEdges() async throws {
        let options = try CLIOptions.parse(["--start", "1000", "--end", "2000"])
        let bricks = try await searchAll(options.configuration).bricks
        #expect(bricks.count == 13)
        #expect(bricks.contains { $0.a == 1_440 && $0.b == 264 && $0.c == 170 })
        #expect(bricks.allSatisfy { (1_000...2_000).contains($0.a) })
    }

    @Test("Profil: entweder start/end oder ranges")
    func profileExclusive() {
        let both = #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"start":1,"end":100,"ranges":[{"start":1,"end":10}]}}"#
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(both.utf8)) }
    }

    @Test("Ungültige --ranges werden abgelehnt", arguments: ["", "1-", "a-b", "1-2-3", "300-200", "1-10,5-20", "20-30,1-5", "0-10"])
    func invalidCLIRanges(_ value: String) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--ranges", value]) }
    }
}
