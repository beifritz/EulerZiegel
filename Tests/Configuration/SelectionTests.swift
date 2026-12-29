import Foundation
import Testing
@testable import EulerZiegelCore

/// Bereichsauswahl: gewählte Bereiche größter Kanten bei fester globaler Untergrenze.
@Suite("Bereichsauswahl")
struct SelectionTests {
    /// Ein Fall: globale Grenzen, Auswahl und Suchweg mit Optionen.
    struct Case: CustomTestStringConvertible, Sendable {
        let path: EulerCore.Path
        let options: EulerCore.Options
        let edges: ClosedRange<Edge>
        let selection: [ClosedRange<Edge>]

        var testDescription: String {
            "\(path.id) \(options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")) \(edges) \(selection)"
        }
    }

    /// Alle Suchwege mit allen Optionskombinationen, je mit Untergrenze 1 und 44.
    static let cases: [Case] = EulerCore.Path.all.flatMap { path in
        // Die direkte Brute Force wächst kubisch; ein kleinerer Bereich hält die Testlaufzeit gering.
        let upper = path.algorithm == .bruteForce && path.mode == .direct ? 700 : 1_000
        return SearchHookTests.optionCombinations(path.options).flatMap { options in
            [Case(path: path, options: options, edges: 1...upper, selection: [201...300, 601...upper]),
             Case(path: path, options: options, edges: 44...upper, selection: [44...119, 200...300, 376...500])]
        }
    }

    @Test("Auswahl liefert genau die Ziegel des Gesamtlaufs in diesen Bereichen", arguments: cases)
    func selectionMatchesFullRun(_ test: Case) async throws {
        let full = try EulerCore.Configuration(from: test.edges.lowerBound, to: test.edges.upperBound,
                                                algorithm: test.path.algorithm, mode: test.path.mode, options: test.options)
        let selected = try EulerCore.Configuration(from: test.edges.lowerBound, to: test.edges.upperBound,
                                                    algorithm: test.path.algorithm, mode: test.path.mode, options: test.options,
                                                    rangeSize: 37, selection: test.selection)
        #expect(selected.selection != [selected.edges])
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

    @Test("Pakete folgen dem Raster ab 1 und enden an Auswahlgrenzen")
    func workRanges() throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 1_000, rangeSize: 40, selection: [10...99, 100...100, 901...1_000])
        #expect(Array(configuration.workRanges) == [10...40, 41...80, 81...99, 100...100, 901...920, 921...960, 961...1_000])
        for package in configuration.workRanges {
            #expect(configuration.package(containing: package.lowerBound) == package)
            #expect(configuration.package(containing: package.upperBound) == package)
        }
        #expect(configuration.package(containing: 101) == nil)
        #expect(configuration.workRangeCount == 7)
        #expect(EulerCore.Progress(configuration: configuration).snapshot().totalRanges == 7)
    }

    @Test("Ohne Auswahl gilt der gesamte Bereich")
    func defaultSelection() throws {
        let configuration = try EulerCore.Configuration(from: 5, to: 250, rangeSize: 100)
        #expect(configuration.selection == [5...250])
        #expect(Array(configuration.workRanges) == [5...100, 101...200, 201...250])
        #expect(try EulerCore.Configuration(from: 5, to: 250, selection: [5...250]).selection == [5...250])
    }

    @Test("Ungültige Auswahl wird mit verletzter Regel und Bereich abgelehnt", arguments: [
        ([], .emptySelection),
        ([0...10], .selectionOutsideEdges(0...10, edges: 1...1_000)),
        ([1...1_001], .selectionOutsideEdges(1...1_001, edges: 1...1_000)),
        ([300...400, 100...200], .overlappingSelection(300...400, 100...200)),
        ([100...200, 200...300], .overlappingSelection(100...200, 200...300)),
    ] as [([ClosedRange<Edge>], EulerCore.Error)])
    func invalidSelection(_ selection: [ClosedRange<Edge>], expected: EulerCore.Error) {
        #expect(throws: expected) {
            try EulerCore.Configuration(from: 1, to: 1_000, selection: selection)
        }
    }

    @Test("Profil reicht die Bereichsprüfung an den Core weiter")
    func profileSelectionErrors() throws {
        /// Meldung der Profilprüfung oder nil, wenn kein `ProfileError` entsteht.
        func message(_ profile: RunProfile) -> String? {
            do { _ = try profile.configuration(); return nil } catch { return (error as? ProfileError)?.message }
        }
        var profile = RunProfile()
        profile.run.ranges = [.init(start: 300, end: 400), .init(start: 100, end: 200)]
        #expect(message(profile) == EulerCore.Error.overlappingSelection(300...400, 100...200).localizedDescription)
        profile.search.minEdge = 150
        profile.run.ranges = [.init(start: 100, end: 200)]
        #expect(message(profile) == EulerCore.Error.selectionOutsideEdges(100...200, edges: 150...200).localizedDescription)
        profile.run.ranges = []
        #expect(message(profile) == EulerCore.Error.emptySelection.localizedDescription)
        profile.run.ranges = [.init(start: 300, end: 200)]
        #expect(message(profile) == "Bereich 300–200: Anfang liegt über dem Ende.")
    }
}

@Suite("Bereichsauswahl in Profil und CLI")
struct SelectionProfileTests {
    @Test("Profil speichert und liest die Auswahl")
    func roundTrip() throws {
        var profile = RunProfile(name: "Auswahl")
        profile.run.ranges = [.init(start: 201, end: 300), .init(start: 801, end: 1_000)]
        let decoded = try RunProfileStore.decode(RunProfileStore.encode(profile))
        #expect(decoded == profile)
        #expect(try decoded.configuration().selection == [201...300, 801...1_000])
        #expect(decoded.run.rangesText == "201...300, 801...1.000" || decoded.run.rangesText == "201...300, 801...1,000")

        let whole = try RunProfileStore.decode(RunProfileStore.encode(RunProfile(name: "Ganz")))
        #expect(whole.run.ranges == [.init(start: 1, end: 1_000)])
    }

    @Test("Unbekannte Felder und ungültige Bereiche im Profil werden abgelehnt", arguments: [
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":10,"step":2}]}}"#,
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":50,"end":10}]}}"#,
        #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[]}}"#
    ])
    func invalidProfile(_ json: String) {
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(json.utf8)) }
    }

    @Test("CLI: --ranges wählt Bereiche der größten Kante, --min-edge die kleinste Kante")
    func cliRanges() throws {
        let options = try CLIOptions.parse(["--ranges", "201-300, 500,801-1000"])
        #expect(options.configuration.selection == [201...300, 500...500, 801...1_000])
        #expect(options.configuration.edges == 1...1_000)
        let span = try CLIOptions.parse(["--ranges", "1000-2000"])
        #expect(span.configuration.selection == [1_000...2_000])
        #expect(span.configuration.contract.lowerEdge == 1)
        let minimum = try CLIOptions.parse(["--ranges", "1000-2000", "--min-edge", "200"])
        #expect(minimum.configuration.edges == 200...2_000)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--ranges", "100-2000", "--min-edge", "200"]) }
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--end", "2000"]) }
    }

    @Test("--ranges 1000-2000 findet auch Ziegel mit kleineren Kanten b und c")
    func smallEdges() async throws {
        let options = try CLIOptions.parse(["--ranges", "1000-2000"])
        let bricks = try await searchAll(options.configuration).bricks
        let expected = try BruteForce.DirectSearch.scan(from: 1, to: 2_000, filters: []).filter { $0.a >= 1_000 && $0.isPrimitive }
        #expect(bricks == expected && !bricks.isEmpty)
        #expect(bricks.contains { $0.c < 1_000 })
        #expect(bricks.allSatisfy { (1_000...2_000).contains($0.a) })
    }

    @Test("Profil: start/end im Block run sind unbekannte Felder")
    func profileExclusive() {
        let both = #"{"name":"x","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"start":1,"end":100}}"#
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(both.utf8)) }
    }

    @Test("Ungültige --ranges werden abgelehnt", arguments: ["", "1-", "a-b", "1-2-3", "300-200", "1-10,5-20", "20-30,1-5", "0-10"])
    func invalidCLIRanges(_ value: String) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--ranges", value]) }
    }
}
