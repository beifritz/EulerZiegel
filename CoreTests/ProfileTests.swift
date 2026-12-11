import Foundation
import Testing
import EulerZiegelCore

@Test("CLI verwendet den regionalen Foundation-Zahlenparser")
func groupedIntegerInput() throws {
    let formatted = 1_234_567.formatted(.number)
    #expect(try CLIOptions.parse(["--end", formatted]).end == 1_234_567)
    #expect(try CLIOptions.parse(["--end", " 1234567 "]).end == 1_234_567)
    #expect(try CLIOptions.parse(["--end", "1x"]).end == 1)
    for invalid in ["abc", "999999999999999999999999"] {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--end", invalid]) }
    }
}

@Test @MainActor func groupedGuiAndCLIInput() throws {
    let value = 1_000.formatted(.number)
    let model = ScanViewModel()
    model.profile.end = 1_000
    model.profile.rangeSize = 1_000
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
    #expect(profile.note.isEmpty)
    #expect(profile.addOns.progress)
    #expect(profile.addOns.enabled && profile.addOns.tripletCount)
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

@Test("Fortschrittseinstellung im Profil und in der CLI")
func progressSetting() throws {
    var profile = RunProfile()
    profile.addOns.progress = false
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).addOns.progress == false)
    #expect(try CLIOptions.parse(["--progress", "off"]).profile.addOns.progress == false)
    #expect(try CLIOptions.parse(["--progress", "on"]).profile.addOns.progress)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--progress", "invalid"]) }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try RunProfileStore.save(profile, to: url)
    #expect(!(try CLIOptions.parse(["--profile", url.path]).profile.addOns.progress))
    #expect(try CLIOptions.parse(["--profile", url.path, "--progress", "on"]).profile.addOns.progress)
    let overridden = try CLIOptions.parse(["--profile", url.path, "--add-ons", "off", "--triplet-count", "off", "--progress", "on"])
    #expect(!overridden.profile.addOns.enabled && !overridden.profile.addOns.tripletCount && overridden.profile.addOns.progress)
    #expect(try CLIOptions.parse(["--cancellation", "off"]).profile.addOns.cancellation == false)
    #expect(try CLIOptions.parse(["--profile", url.path, "--cancellation", "off"]).profile.addOns.cancellation == false)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--cancellation", "invalid"]) }
}

@Test("Add-on-Block: Defaults, Teilangaben und Ablehnung des flachen Altformats")
func addOnsBlock() throws {
    let base = #"{"name":"Block","start":1,"end":100,"algorithm":"gaussian","mode":"side-pairs""#
    let partial = try RunProfileStore.decode(Data((base + #","addOns":{"enabled":false,"progress":false}}"#).utf8))
    #expect(!partial.addOns.enabled && !partial.addOns.progress)
    #expect(partial.addOns.cancellation && partial.addOns.tripletCount && partial.addOns.sidePairCapacity == 4)
    #expect(!partial.addOns.filterStatistics)
    let counting = try RunProfileStore.decode(Data((base + #","addOns":{"filterStatistics":true}}"#).utf8))
    #expect(counting.addOns.filterStatistics)
    #expect(try CLIOptions.parse(["--filter-stats", "on"]).profile.addOns.filterStatistics)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--filter-stats", "invalid"]) }
    #expect(!partial.addOns.signposts)
    #expect(try CLIOptions.parse(["--signposts", "on"]).profile.addOns.signposts)
    for legacy in [#","addOns":true}"#, #","progress":false}"#, #","tripletCount":true}"#, #","sidePairCapacity":4}"#] {
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data((base + legacy).utf8)) }
    }
}

@Test("GUI behält Einzeleinstellungen bei ausgeschalteten Add-ons")
@MainActor func guiAddOnSettings() async throws {
    let model = ScanViewModel()
    model.profile.end = 240
    model.profile.addOns.enabled = false
    model.profile.addOns.progress = true
    model.profile.addOns.tripletCount = true
    model.profile.addOns.sidePairCapacity = 7
    let decoded = try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile()))
    #expect(!decoded.addOns.enabled && decoded.addOns.progress && decoded.addOns.tripletCount && decoded.addOns.sidePairCapacity == 7)
    model.scan()
    await model.scanTask?.value
    #expect(model.phaseProgress == nil)
    #expect(model.totalBrickCount == 1)
    model.profile.addOns.enabled = true
    #expect(model.profile.addOns.progress && model.profile.addOns.tripletCount)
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
    #expect(model.profile.workers == 3)
    #expect(model.profile.rangeSize == 71)
    #expect(try model.makeProfile() == profile)
    model.profile.workers = 4
    model.profile.rangeSize = 23
    #expect(try model.makeProfile().workers == 4)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile())).rangeSize == 23)
    for invalid in [0, -1] {
        model.profile.workers = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
        model.profile.workers = 3
        model.profile.rangeSize = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
    }
    model.profile.rangeSize = 71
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
        let profile = RunProfile(name: "Vergleich", note: "Erste Zeile\nZweite Zeile", start: 1, end: 240, algorithm: .bruteForce)
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try RunProfileStore.save(profile, to: url)
        #expect(try RunProfileStore.load(from: url) == profile)
        let options = try CLIOptions.parse(["--profile", url.path, "--all"])
        #expect(options.profile == profile)
        #expect(options.showAll)
        #expect(try await searchAll(options.profile.configuration()).bricks
            == [Brick(a: 44, b: 117, c: 240)].compactMap { $0 })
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
        #"{"name":"Test","start":1,"end":100,"algorithm":"gaussian","mode":"direct"}"#,
        #"{"name":"Test","start":1,"end":100,"algorithm":"gaussian","mode":"side-pairs","filters":"parity"}"#,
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
        let profile = RunProfile(name: "GUI", note: "Notiz\nmit zweiter Zeile", start: 5, end: 240, algorithm: .bruteForce)
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        try Data("invalid".utf8).write(to: url)
        model.loadProfile(from: url)
        #expect(model.errorMessage != nil)
        #expect(try model.makeProfile() == profile)
        model.profile.start = 0
        model.scan()
        #expect(!model.isScanning)
        #expect(model.errorMessage != nil)
    }

}

@Test("Alle hinterlegten Profile verwenden das aktuelle Format", arguments: [
    "CLI-Debug/Golden.json", "CLI-Debug/Parallel.json", "CLI-Debug/Coverage.json",
    "CLI-Release/Benchmark.json", "CLI-Release/Compare.json",
    "CoreTests/vergleich.json", "Misc/100mil-Release.json", "Misc/maxA-Release.json",
    "Misc/maxA-Release-Gauss.json", "Misc/Profiling-WorkerOne.json", "Misc/Test-Release.json",
    "Misc/Addons-Gauss.json"
])
func storedProfiles(path: String) throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    let url = root.appendingPathComponent("Profiles/\(path)")
    let data = try Data(contentsOf: url)
    let profile = try RunProfileStore.decode(data)
    let expectedKeys: Set<String> = ["name", "note", "start", "end", "algorithm", "mode", "filters", "workers", "rangeSize", "addOns"]
    let requiredKeys: Set<String> = ["name", "start", "end", "algorithm", "mode"]
    let input = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(requiredKeys.isSubset(of: Set(input.keys)))
    #expect(Set(input.keys).isSubset(of: expectedKeys))
    let encoded = try RunProfileStore.encode(profile)
    let output = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    #expect(Set(output.keys) == expectedKeys)
    let addOnKeys: Set<String> = ["enabled", "cancellation", "progress", "tripletCount", "sidePairCapacity", "filterStatistics", "signposts"]
    let block = try #require(output["addOns"] as? [String: Any])
    #expect(Set(block.keys) == addOnKeys)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)) == profile)
}

extension ProfileTests {
    @Test("CLI und Profil erhalten alle zulässigen Algorithmus-, Modus- und Filterkombinationen")
    func cliAlgorithms() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.profile.algorithm == .euclid)
        #expect(defaults.profile.mode == .sidePairs)
        #expect(defaults.profile.workers == 1)
        #expect(defaults.profile.rangeSize == 100_000)
        for algorithm in ["euclid", "brute-force", "gaussian"] {
            for mode in ["direct", "side-pairs"] where algorithm != "gaussian" || mode == "side-pairs" {
                for filter in (algorithm == "brute-force" ? ["none", "parity", "residues", "parity,residues"] : ["none"]) {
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
        #expect(throws: ProfileError.self) {
            try CLIOptions.parse(["--algo", "euclid", "--filters", "parity"])
        }
        #expect(throws: ProfileError.self) {
            try CLIOptions.parse(["--algo", "gaussian", "--mode", "direct"])
        }
        #expect(throws: ProfileError.self) {
            try CLIOptions.parse(["--algo", "gaussian", "--filters", "parity"])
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

@Test("Seitenpaar-Reservierung in Profil und CLI")
func sidePairCapacitySetting() throws {
    var profile = RunProfile()
    #expect(profile.addOns.sidePairCapacity == 4)
    profile.addOns.sidePairCapacity = 12
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).addOns.sidePairCapacity == 12)
    #expect(try CLIOptions.parse(["--side-pair-capacity", "0"]).profile.addOns.sidePairCapacity == 0)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--side-pair-capacity", "-1"]) }
    profile.addOns.sidePairCapacity = -1
    #expect(throws: ProfileError.self) { try profile.validate() }
    let old = """
    {"name":"Alt","start":1,"end":100,"algorithm":"euclid","mode":"side-pairs"}
    """
    #expect(try RunProfileStore.decode(Data(old.utf8)).addOns.sidePairCapacity == 4)
}
