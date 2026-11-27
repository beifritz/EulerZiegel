import Foundation
import Testing
import EulerZiegelCore

@Test("Regionale Tausendergruppen werden korrekt und streng gelesen")
func groupedIntegerInput() throws {
    let german = Locale(identifier: "de_DE")
    let american = Locale(identifier: "en_US")
    #expect(InputNumber.format(1_234_567, locale: german) == "1.234.567")
    #expect(InputNumber.parse("1.234.567", locale: german) == 1_234_567)
    #expect(InputNumber.parse(" 1234567 ", locale: german) == 1_234_567)
    #expect(InputNumber.parse("1,234,567", locale: american) == 1_234_567)
    for invalid in ["1.23", "12.34", "1..000", "1.000x", "1,000", "9.999.999.999.999.999.999.999"] {
        #expect(InputNumber.parse(invalid, locale: german) == nil)
    }
}

@Test @MainActor func groupedGuiAndCLIInput() throws {
    let value = InputNumber.format(1_000)
    let model = ScanViewModel()
    model.endText = value
    model.rangeSizeText = value
    #expect(try model.makeProfile().end == 1_000)
    #expect(try model.makeProfile().rangeSize == 1_000)
    let cli = try CLIOptions.parse(["--end", value, "--range-size", value])
    #expect(cli.end == 1_000)
    #expect(cli.profile.rangeSize == 1_000)
    let encoded = try RunProfileStore.encode(model.makeProfile())
    let decoded = try RunProfileStore.decode(encoded)
    #expect(decoded.end == 1_000)
    #expect(decoded.rangeSize == 1_000)
}

@Test func profileDefaults() throws {
    let minimal = #"{"name":"Minimal","start":1,"end":240,"algorithm":"euclid","mode":"side-pairs"}"#
    let profile = try RunProfileStore.decode(Data(minimal.utf8))
    #expect(profile.workers == 1)
    #expect(profile.rangeSize == 100_000)
    for field in ["workers", "rangeSize"] {
        for value in ["0", "-1", "null", #""falsch""#] {
            let json = String(minimal.dropLast()) + ",\"\(field)\":\(value)}"
            #expect(throws: (any Error).self) { try RunProfileStore.decode(Data(json.utf8)) }
        }
    }
    let configured = RunProfile(name: "Parallel", end: 240, workers: 3, rangeSize: 71)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(configured)) == configured)
    let options = try configured.configuration()
    #expect(options.rangeSize == 71)
    #expect(options.workers == 3)
}

@Test @MainActor func guiPreservesParallelProfile() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    let profile = RunProfile(name: "Parallel", end: 240, workers: 3, rangeSize: 71)
    try RunProfileStore.save(profile, to: url)
    let model = ScanViewModel { received in
        #expect(received.workers == 3)
        #expect(received.rangeSize == 71)
        return []
    }
    model.loadProfile(from: url)
    #expect(model.workersText == "3")
    #expect(model.rangeSizeText == "71")
    #expect(try model.makeProfile() == profile)
    model.workersText = " 4 "
    model.rangeSizeText = "23"
    #expect(try model.makeProfile().workers == 4)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile())).rangeSize == 23)
    for invalid in ["", "abc", "0", "-1", "999999999999999999999999"] {
        model.workersText = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
        model.workersText = "3"
        model.rangeSizeText = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
    }
    model.rangeSizeText = "71"
    model.scan()
    await model.scanTask?.value
    #expect(model.errorMessage == nil)
}

@Suite("Laufprofile und CLI")
struct ProfileTests {
    private func temporaryURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    }

    @Test("Speichern, Laden und CLI verwenden dasselbe Profil")
    func roundTrip() async throws {
        let profile = RunProfile(name: "Vergleich", start: 1, end: 240, algorithm: .bruteForce)
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try RunProfileStore.save(profile, to: url)
        #expect(try RunProfileStore.load(from: url) == profile)
        let options = try CLIOptions.parse(["--profile", url.path, "--all"])
        #expect(options.profile == profile)
        #expect(options.showAll)
        #expect(try await EulerCore.search(options.profile.configuration()).bricks
            == [Brick(a: 44, b: 117, c: 240)])
    }

    @Test("Hinterlegtes Vergleichsprofil ist gültig")
    func exampleProfile() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let profile = try RunProfileStore.load(from: root.appendingPathComponent("Profiles/CoreTests/vergleich.json"))
        #expect(profile.name == "Vergleich bis 1000")
        #expect(profile.start == 1)
        #expect(profile.end == 1000)
        #expect(profile.mode == .sidePairs)
        #expect(profile.algorithm == .bruteForce)
        #expect(profile.filters == .parity)
    }

    @Test("Ungültige Profile werden zurückgewiesen", arguments: [
        #"{"name":" ","start":1,"end":100,"algorithm":"euclid","mode":"side-pairs"}"#,
        #"{"name":"Test","start":0,"end":100,"algorithm":"euclid","mode":"side-pairs"}"#,
        #"{"name":"Test","start":100,"end":1,"algorithm":"euclid","mode":"side-pairs"}"#,
        #"{"name":"Test","start":1,"end":100,"algorithm":"unknown","mode":"side-pairs"}"#,
        #"{"name":"Test","start":1,"end":100,"algorithm":"euclid","mode":"unknown"}"#,
        #"{"name":"Test","start":1,"end":100,"algorithm":"euclid","mode":"side-pairs","filters":"unknown"}"#,
        #"{"name":"Test","start":"1","end":100,"algorithm":"euclid","mode":"side-pairs"}"#,
        #"{"name":"Test"}"#,
        "not json"
    ])
    func invalidProfiles(json: String) {
        #expect(throws: ProfileError.self) {
            try RunProfileStore.decode(Data(json.utf8))
        }
    }

    @Test("Ungültiges Speichern lässt vorhandene Datei unverändert")
    func invalidSaveDoesNotOverwrite() throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let original = RunProfile()
        try RunProfileStore.save(original, to: url)
        #expect(throws: ProfileError.self) {
            try RunProfileStore.save(RunProfile(start: 0), to: url)
        }
        #expect(try RunProfileStore.load(from: url) == original)
    }

    @Test("CLI übernimmt Grenzen, Modus und Ausgabeoptionen")
    func directArguments() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.start == 1)
        #expect(defaults.end == 100)
        let options = try CLIOptions.parse([
            "--start", "10", "--end", "300", "--algo", "brute-force", "--mode", "direct", "--filters", "none", "--all"
        ])
        #expect(options.start == 10)
        #expect(options.end == 300)
        #expect(options.strategyName == "brute-force/direct/none")
        #expect(options.showAll)
    }

    @Test("Widersprüchliche oder unvollständige CLI-Argumente werden abgelehnt", arguments: [
        ["--profile"],
        ["--profile", "x.json", "--profile", "y.json"],
        ["--profile", "x.json", "--end", "100"],
        ["--start", "1", "--profile", "x.json"],
        ["--end", "abc"],
        ["--unknown", "123"]
    ])
    func invalidArguments(arguments: [String]) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
    }

    @Test("Fehlende Datei wird als Fehler gemeldet")
    func missingFile() {
        #expect(throws: (any Error).self) {
            try CLIOptions.parse(["--profile", temporaryURL().path])
        }
    }

    @Test("GUI übernimmt Profile und behält Eingaben bei Ladefehlern")
    @MainActor
    func guiProfile() throws {
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let profile = RunProfile(name: "GUI", start: 5, end: 240, algorithm: .bruteForce)
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        try Data("invalid".utf8).write(to: url)
        model.loadProfile(from: url)
        #expect(model.errorMessage != nil)
        #expect(try model.makeProfile() == profile)
        model.startText = "keine Zahl"
        model.scan()
        #expect(!model.isScanning)
        #expect(model.errorMessage != nil)
    }

}

@Test("Alle hinterlegten Profile verwenden das aktuelle Format", arguments: [
    "CLI-Debug/euclid_direct.json", "CLI-Debug/brute-force_direct.json", "CLI-Debug/brute-force_direct_filters.json",
    "CLI-Debug/euclid_side-pairs_filters.json",
    "CLI-Release/euclid_direct.json", "CLI-Release/brute-force_direct.json", "CLI-Release/brute-force_direct_filters.json",
    "CLI-Release/euclid_side-pairs_filters.json",
    "CoreTests/vergleich.json"
])
func storedProfiles(path: String) throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let url = root.appendingPathComponent("Profiles/\(path)")
    let data = try Data(contentsOf: url)
    let profile = try RunProfileStore.decode(data)
    let expectedKeys: Set<String> = ["name", "start", "end", "algorithm", "mode", "filters", "workers", "rangeSize"]
    let requiredKeys: Set<String> = ["name", "start", "end", "algorithm", "mode"]
    let input = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(requiredKeys.isSubset(of: Set(input.keys)))
    #expect(Set(input.keys).isSubset(of: expectedKeys))
    let encoded = try RunProfileStore.encode(profile)
    let output = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    #expect(Set(output.keys) == expectedKeys)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)) == profile)
}

extension ProfileTests {
    @Test("CLI und Profil erhalten alle Algorithmus-, Modus- und Filterkombinationen")
    func cliAlgorithms() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.profile.algorithm == .euclid)
        #expect(defaults.profile.mode == .sidePairs)
        #expect(defaults.profile.workers == 1)
        #expect(defaults.profile.rangeSize == 100_000)
        for algorithm in ["euclid", "brute-force"] {
            for mode in ["direct", "side-pairs"] {
                for filter in ["none", "parity", "residues", "parity,residues"] {
                    let options = try CLIOptions.parse([
                        "--algo", algorithm, "--mode", mode, "--filters", filter,
                        "--workers", "3", "--range-size", "71"
                    ])
                    #expect(options.profile.algorithm.rawValue == algorithm)
                    #expect(options.profile.mode.rawValue == mode)
                    #expect(options.profile.filters.rawValue == filter)
                    #expect(options.profile.workers == 3)
                    #expect(options.profile.rangeSize == 71)
                    #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
                }
            }
        }
    }

    @Test(arguments: [
        ["--workers"], ["--mode"], ["--workers", "0"], ["--range-size", "-1"],
        ["--workers", "abc"], ["--range-size", "999999999999999999999999"],
        ["--algo", "unknown"], ["--mode", "unknown"],
        ["--parity", "odd-stride"],
        ["--algo", "brute-force", "--filters", "unknown"],
        ["--strategy", "side-pair"], ["--generator", "mn"],
        ["--workers", "2", "--profile", "x.json"],
        ["--profile", "x.json", "--range-size", "71"]
    ])
    func invalidCLI(arguments: [String]) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
    }
}
