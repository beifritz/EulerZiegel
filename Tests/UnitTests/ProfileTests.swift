import Foundation
import Testing
import EulerZiegelCore

extension RunProfileStore {
    /// Schreibt ein Profil für Tests; die GUI speichert über `encode` und den Dateidialog.
    static func save(_ profile: RunProfile, to url: URL) throws {
        try encode(profile).write(to: url, options: .atomic)
    }
}

extension RunProfile {
    /// Erstellt ein Profil aus Einzelwerten für Tests; fehlende Werte erhalten die Standards.
    /// Produktiv entstehen Profile aus JSON oder aus `RunProfile()`.
    init(name: String = "Standard", note: String = "", ranges: [EdgeRange] = [EdgeRange(start: 1, end: 1_000)],
         algorithm: EulerCore.Algorithm = EulerCore.Configuration.defaultAlgorithm,
         mode: EulerCore.Mode = EulerCore.Configuration.defaultMode,
         workers: Int = EulerCore.Configuration.defaultWorkers, rangeSize: Int = EulerCore.Configuration.defaultRangeSize,
         options: EulerCore.Options = [:], addOns: AddOns = AddOns()) {
        self.init()
        self.name = name
        self.note = note
        self.search = Search(algorithm: algorithm, mode: mode, options: options)
        self.run = Run(ranges: ranges, workers: workers, rangeSize: rangeSize)
        self.addOns = addOns
    }
}

@Test("Laufzeitformat folgt der Locale", arguments: ["de_DE", "en_US"])
func localizedRunDuration(identifier: String) {
    let style = RunDurationFormat.style.locale(Locale(identifier: identifier))
    let separator = identifier == "de_DE" ? "," : "."
    #expect(Duration.zero.formatted(style) == "0\(separator)000s")
    #expect(Duration.milliseconds(125).formatted(style) == "0\(separator)125s")
    let minutes = identifier == "de_DE" ? "1min" : "1m"
    #expect(Duration.seconds(61.125).formatted(style) == "\(minutes) 1\(separator)125s")
}

@Test("CLI verwendet den regionalen Foundation-Zahlenparser")
func groupedIntegerInput() throws {
    let formatted = 1_234_567.formatted(.number)
    #expect(try CLIOptions.parse(["--range-size", formatted]).profile.run.rangeSize == 1_234_567)
    #expect(try CLIOptions.parse(["--range-size", " 1234567 "]).profile.run.rangeSize == 1_234_567)
    #expect(try CLIOptions.parse(["--range-size", "1x"]).profile.run.rangeSize == 1)
    for invalid in ["abc", "999999999999999999999999"] {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--range-size", invalid]) }
    }
}

@Test("--tune schlägt Worker und Paketgröße vor, ausdrückliche Werte haben Vorrang")
func cliTune() throws {
    let tuned = try CLIOptions.parse(["--ranges", "1-5000000", "--tune"], processors: 10)
    #expect(tuned.tuned && tuned.profile.run.workers == 10 && tuned.profile.run.rangeSize == 100_000)
    #expect(tuned.configuration.workers == 10 && tuned.configuration.rangeSize == 100_000)
    let large = try CLIOptions.parse(["--ranges", "1-10000000", "--tune"], processors: 10)
    #expect(large.configuration.rangeSize == 100_000 && large.configuration.workers == 10)
    let mixed = try CLIOptions.parse(["--tune", "--workers", "3", "--ranges", "1-5000000"], processors: 10)
    #expect(mixed.profile.run.workers == 3 && mixed.profile.run.rangeSize == 100_000)
    let plain = try CLIOptions.parse(["--ranges", "1-5000000"], processors: 10)
    #expect(!plain.tuned && plain.profile.run.workers == EulerCore.Configuration.defaultWorkers)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--check", "1", "--tune"], processors: 10) }
    #expect(try CLIOptions.parse(["--check", "1", "--ranges", "1-1000", "--tune"], processors: 10).tuned)
}

@Test("GUI, CLI und Profil übernehmen Zahlen mit Tausendertrennung gleich") @MainActor
func groupedGuiAndCLIInput() throws {
    let value = 1_000.formatted(.number)
    let model = ScanViewModel()
    model.profile.run.ranges = [.init(start: 1, end: 1_000)]
    model.profile.run.rangeSize = 1_000
    #expect(try model.makeProfile().run.span == 1...1_000)
    #expect(try model.makeProfile().run.rangeSize == 1_000)
    let cli = try CLIOptions.parse(["--min-edge", value, "--range-size", value, "--ranges", "1000-2000"])
    #expect(cli.profile.search.minEdge == 1_000)
    #expect(cli.profile.run.rangeSize == 1_000)
    let encoded = try RunProfileStore.encode(model.makeProfile())
    let decoded = try RunProfileStore.decode(encoded)
    #expect(decoded.run.span == 1...1_000)
    #expect(decoded.run.rangeSize == 1_000)
}

@Test("Fehlende Felder erhalten Standards, ungültige Worker und Paketgrößen werden abgelehnt")
func profileDefaults() throws {
    let minimal = #"{"name":"Minimal","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":240}]}}"#
    let profile = try RunProfileStore.decode(Data(minimal.utf8))
    #expect(profile.note.isEmpty)
    #expect(profile.addOns.general.progress)
    #expect(profile.addOns.enabled && profile.addOns.path.tripletCount)
    #expect(profile.run.workers == 1)
    #expect(profile.run.rangeSize == 100_000)
    for field in ["workers", "rangeSize"] {
        for value in ["0", "-1", "null", #""falsch""#] {
            let json = minimal.replacingOccurrences(of: #""end":240}]}"#, with: "\"end\":240}],\"\(field)\":\(value)}")
            #expect(throws: (any Error).self) { try RunProfileStore.decode(Data(json.utf8)) }
        }
    }
    let configured = RunProfile(name: "Parallel", ranges: [.init(start: 1, end: 240)], workers: 3, rangeSize: 71)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(configured)) == configured)
    let options = try configured.configuration()
    #expect(options.rangeSize == 71)
    #expect(options.workers == 3)
}

@Test("Fortschrittseinstellung im Profil und in der CLI")
func progressSetting() throws {
    var profile = RunProfile()
    profile.addOns.general.progress = false
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).addOns.general.progress == false)
    #expect(try CLIOptions.parse(["--progress", "off"]).profile.addOns.general.progress == false)
    #expect(try CLIOptions.parse(["--progress", "on"]).profile.addOns.general.progress)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--progress", "invalid"]) }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try RunProfileStore.save(profile, to: url)
    #expect(!(try CLIOptions.parse(["--profile", url.path]).profile.addOns.general.progress))
    #expect(try CLIOptions.parse(["--profile", url.path, "--progress", "on"]).profile.addOns.general.progress)
    let overridden = try CLIOptions.parse(["--profile", url.path, "--add-ons", "off", "--triplet-count", "off", "--progress", "on"])
    #expect(!overridden.profile.addOns.enabled && !overridden.profile.addOns.path.tripletCount && overridden.profile.addOns.general.progress)
    #expect(try CLIOptions.parse(["--cancellation", "off"]).profile.addOns.general.cancellation == false)
    #expect(try CLIOptions.parse(["--profile", url.path, "--cancellation", "off"]).profile.addOns.general.cancellation == false)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--cancellation", "invalid"]) }
}

@Test("Zeitbudget: Textform, Profilfeld nur wenn gesetzt, CLI auch mit Profil")
func timeLimitSetting() throws {
    let format = TimeBudget.Format()
    for (text, seconds) in [("90m", 5_400), ("1h30m", 5_400), ("8h", 28_800), ("45s", 45), ("120", 120), (" 2h 5s ", 7_205)] {
        #expect(try format.parseStrategy.parse(text) == seconds)
    }
    #expect(format.format(5_400) == "1h30m" && format.format(28_800) == "8h" && format.format(61) == "1m1s")
    for text in ["", "0", "0m", "abc", "5x", "1h1h", "m", "90m1"] {
        #expect(throws: ProfileError.self) { try format.parseStrategy.parse(text) }
    }

    var profile = RunProfile()
    #expect(!String(decoding: try RunProfileStore.encode(profile), as: UTF8.self).contains("timeLimit"))
    profile.run.timeLimit = 5_400
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).run.timeLimit == 5_400)
    profile.run.timeLimit = 0
    #expect(throws: ProfileError.self) { try profile.configuration() }

    #expect(try CLIOptions.parse(["--time-limit", "90m"]).profile.run.timeLimit == 5_400)
    #expect(try CLIOptions.parse([]).profile.run.timeLimit == nil)
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try RunProfileStore.save(RunProfile(), to: url)
    #expect(try CLIOptions.parse(["--profile", url.path, "--time-limit", "8h"]).profile.run.timeLimit == 28_800)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--time-limit", "1x"]) }
    #expect(try CLIOptions.parse(["--time-limit", "1h", "--check", "1"]).profile.run.timeLimit == 3_600)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--time-limit", "1h", "--series"]) }
}

@Test("--name setzt den Profilnamen, auch mit --profile")
func nameOverride() throws {
    #expect(try CLIOptions.parse([]).profile.name == "Standard")
    #expect(try CLIOptions.parse(["--name", "Nachtlauf"]).profile.name == "Nachtlauf")
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try RunProfileStore.save(RunProfile(name: "Datei"), to: url)
    #expect(try CLIOptions.parse(["--profile", url.path]).profile.name == "Datei")
    #expect(try CLIOptions.parse(["--profile", url.path, "--name", "Nachtlauf"]).profile.name == "Nachtlauf")
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--name", " "]) }
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--name", "a", "--name", "b"]) }
}

@Test("Unbekannte Felder werden in jedem Block abgelehnt, auch aus früheren Formaten")
func unknownFields() throws {
    let flat = #"{"name":"Alt","start":1,"end":100,"algorithm":"euclid","mode":"side-pairs"}"#
    #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(flat.utf8)) }
    let typo = #"{"name":"T","search":{"algorithm":"euclid","mode":"direct"},"run":{"ranges":[{"start":1,"end":100}],"worker":2}}"#
    let error = try #require(throws: ProfileError.self) { try RunProfileStore.decode(Data(typo.utf8)) }
    #expect(error.message.contains("'run'") && error.message.contains("worker"))
    let nested = #"{"name":"T","search":{"algorithm":"euclid","mode":"direct"},"run":{"ranges":[{"start":1,"end":100}]},"addOns":{"general":{"progres":true}}}"#
    #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data(nested.utf8)) }
}

@Test("Add-on-Block: Defaults, Teilangaben und Ablehnung unbekannter Felder")
func addOnsBlock() throws {
    let base = #"{"name":"Block","search":{"algorithm":"gaussian","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":100}]}"#
    let partial = try RunProfileStore.decode(Data((base + #","addOns":{"enabled":false,"general":{"progress":false}}}"#).utf8))
    #expect(!partial.addOns.enabled && !partial.addOns.general.progress)
    #expect(partial.addOns.general.cancellation && partial.addOns.path.tripletCount && partial.addOns.path.sidePairCapacity == 0)
    #expect(!partial.addOns.path.filterStatistics)
    let counting = try RunProfileStore.decode(Data((base + #","addOns":{"path":{"filterStatistics":true}}}"#).utf8))
    #expect(counting.addOns.path.filterStatistics)
    #expect(try CLIOptions.parse(["--filter-stats", "on"]).profile.addOns.path.filterStatistics)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--filter-stats", "invalid"]) }
    #expect(!partial.addOns.general.signposts)
    #expect(try CLIOptions.parse(["--signposts", "on"]).profile.addOns.general.signposts)
    for legacy in [#","addOns":true}"#, #","progress":false}"#, #","tripletCount":true}"#, #","sidePairCapacity":4}"#,
                   #","addOns":{"progress":false}}"#, #","addOns":{"filterStatistics":true}}"#, #","start":1}"#] {
        #expect(throws: ProfileError.self) { try RunProfileStore.decode(Data((base + legacy).utf8)) }
    }
}

@Test("GUI behält Einzeleinstellungen bei ausgeschalteten Add-ons")
@MainActor func guiAddOnSettings() async throws {
    let model = ScanViewModel()
    model.profile.run.ranges = [.init(start: 1, end: 240)]
    model.profile.addOns.enabled = false
    model.profile.addOns.general.progress = true
    model.profile.addOns.path.tripletCount = true
    model.profile.addOns.path.sidePairCapacity = 7
    let decoded = try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile()))
    #expect(!decoded.addOns.enabled && decoded.addOns.general.progress && decoded.addOns.path.tripletCount && decoded.addOns.path.sidePairCapacity == 7)
    model.scan()
    await model.scanTask?.value
    #expect(model.phaseProgress == nil)
    #expect(model.receivedBrickCount == 1)
    model.profile.addOns.enabled = true
    #expect(model.profile.addOns.general.progress && model.profile.addOns.path.tripletCount)
}

@Test("Geladenes Profil behält Worker und Paketgröße bis zur Suche") @MainActor
func guiPreservesParallelProfile() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    let profile = RunProfile(name: "Parallel", ranges: [.init(start: 1, end: 240)], workers: 3, rangeSize: 71)
    try RunProfileStore.save(profile, to: url)
    let model = ScanViewModel { received in
        #expect(received.run.workers == 3)
        #expect(received.run.rangeSize == 71)
        return []
    }
    model.loadProfile(from: url)
    #expect(model.profile.run.workers == 3)
    #expect(model.profile.run.rangeSize == 71)
    #expect(try model.makeProfile() == profile)
    model.profile.run.workers = 4
    model.profile.run.rangeSize = 23
    #expect(try model.makeProfile().run.workers == 4)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile())).run.rangeSize == 23)
    for invalid in [0, -1] {
        model.profile.run.workers = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
        model.profile.run.workers = 3
        model.profile.run.rangeSize = invalid
        #expect(throws: (any Error).self) { try model.makeProfile() }
    }
    model.profile.run.rangeSize = 71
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
        let profile = RunProfile(name: "Vergleich", note: "Erste Zeile\nZweite Zeile", ranges: [.init(start: 1, end: 240)], algorithm: .bruteForce)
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
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let profile = try RunProfileStore.load(from: root.appendingPathComponent("Profiles/CoreTests/Vergleich.json"))
        #expect(profile.name == "Vergleich")
        #expect(profile.run.ranges == [.init(start: 1, end: 1_000)])
        #expect(profile.search.mode == .sidePairs)
        #expect(profile.search.algorithm == .bruteForce)
        #expect(profile.search.options == ["lowerBound": "on", "parity": "on"])
    }

    @Test("Ungültige Profile werden zurückgewiesen", arguments: [
        #"{"name":" ","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":0,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":100,"end":1}]}}"#,
        #"{"name":"Test","search":{"algorithm":"unknown","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"euclid","mode":"unknown"},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"brute-force","mode":"side-pairs","filters":"parity"},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"gaussian","mode":"side-pairs","options":{"parity":"on"}},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"gaussian","mode":"side-pairs","options":{"masks":"none"}},"run":{"ranges":[{"start":1,"end":100}]}}"#,
        #"{"name":"Test","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":"1","end":100}]}}"#,
        #"{"name":"Test"}"#,
        "not json"
    ])
    func invalidProfiles(json: String) {
        #expect(throws: ProfileError.self) {
            try RunProfileStore.decode(Data(json.utf8))
        }
    }

    @Test("Ungültige Profile werden nicht kodiert")
    func invalidProfileIsNotEncoded() {
        #expect(throws: ProfileError.self) {
            try RunProfileStore.encode(RunProfile(ranges: [.init(start: 0, end: 1_000)]))
        }
    }

    @Test("CLI übernimmt Grenzen, Modus und Ausgabeoptionen")
    func directArguments() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.configuration.selection == [1...100])
        let options = try CLIOptions.parse([
            "--ranges", "10-300", "--algo", "brute-force", "--mode", "direct", "--option", "parity=on", "--all"
        ])
        #expect(options.configuration.selection == [10...300])
        #expect(options.configuration.path.id == "brute-force/direct")
        #expect(CapabilityText.selectedOptions(options.profile) == "lowerBound=off, parity=on, residues=off")
        #expect(options.showAll)
    }

    @Test("Widersprüchliche oder unvollständige CLI-Argumente werden abgelehnt", arguments: [
        ["--profile"],
        ["--profile", "x.json", "--profile", "y.json"],
        ["--profile", "x.json", "--ranges", "1-100"],
        ["--ranges", "1-100", "--profile", "x.json"],
        ["--ranges", "abc"],
        ["--start", "1"],
        ["--end", "100"],
        ["--unknown", "123"],
        ["--backup"],
        ["--backup", "a.sqlite", "--backup", "b.sqlite"],
        ["--backup", "a.sqlite", "--series"],
        ["--backup", "a.sqlite", "--check", "1"],
        ["--gaps"],
        ["--gaps", "1", "--series"],
        ["--gaps", "1", "--continue", "1"],
        ["--gaps", "1", "--backup", "a.sqlite"],
        ["--count"], ["--count", "1"], ["--stats", ""],
        ["--stats", "1", "--stats", "2"],
        ["--stats", "1", "--gaps", "1"],
        ["--stats", "1", "--check", "1"],
        ["--stats", "1", "--time-limit", "1h"]
    ])
    func invalidArguments(arguments: [String]) {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
    }

    @Test("--stats wählt die Zählreihe einer Reihe und nutzt die Datenbank")
    func statsArgument() throws {
        let options = try CLIOptions.parse(["--stats", "3", "--store", "/tmp/x.sqlite"])
        #expect(options.stats == .series("3") && options.usesStore && options.storePath == "/tmp/x.sqlite")
        #expect(try CLIOptions.parse(["--stats"]).stats == .all)
        #expect(try CLIOptions.parse(["--stats", "--store", "/tmp/x.sqlite"]).stats == .all)
        #expect(try CLIOptions.parse(["--stats", "Meine Reihe"]).stats == .series("Meine Reihe"))
        #expect(try CLIOptions.parse([]).stats == nil)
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
        let profile = RunProfile(name: "GUI", note: "Notiz\nmit zweiter Zeile", ranges: [.init(start: 5, end: 240)], algorithm: .bruteForce)
        try RunProfileStore.save(profile, to: url)
        let model = ScanViewModel()
        model.loadProfile(from: url)
        #expect(try model.makeProfile() == profile)
        try Data("invalid".utf8).write(to: url)
        model.loadProfile(from: url)
        #expect(model.errorMessage != nil)
        #expect(try model.makeProfile() == profile)
        model.profile.run.ranges = [.init(start: 0, end: 240)]
        model.scan()
        #expect(!model.isScanning)
        #expect(model.errorMessage != nil)
    }

}

/// Alle Profildateien unter `Profiles/`, relativ zu diesem Ordner; neue Dateien werden automatisch geprüft.
private let storedProfilePaths: [String] = {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Profiles")
    let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
        .compactMap { $0 as? URL }.filter { $0.pathExtension == "json" } ?? []
    return files.map { String($0.standardizedFileURL.path.dropFirst(root.standardizedFileURL.path.count + 1)) }.sorted()
}()

@Test("Profilordner wird gefunden")
func storedProfilesFound() {
    #expect(storedProfilePaths.contains("CoreTests/Vergleich.json"))
}

@Test("Alle hinterlegten Profile verwenden das aktuelle Format", arguments: storedProfilePaths)
func storedProfiles(path: String) throws {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let url = root.appendingPathComponent("Profiles/\(path)")
    let data = try Data(contentsOf: url)
    let profile = try RunProfileStore.decode(data)
    let expectedKeys: Set<String> = ["name", "note", "search", "run", "addOns"]
    let requiredKeys: Set<String> = ["name", "search", "run"]
    let input = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(requiredKeys.isSubset(of: Set(input.keys)))
    #expect(Set(input.keys).isSubset(of: expectedKeys))
    let encoded = try RunProfileStore.encode(profile)
    let output = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    #expect(Set(output.keys) == expectedKeys)
    let block = try #require(output["addOns"] as? [String: Any])
    #expect(Set(block.keys) == ["enabled", "general", "path"])
    #expect(Set(try #require(block["general"] as? [String: Any]).keys) == ["cancellation", "progress", "signposts"])
    #expect(Set(try #require(block["path"] as? [String: Any]).keys) == ["tripletCount", "sidePairCapacity", "filterStatistics"])
    #expect(Set(try #require(output["search"] as? [String: Any]).keys) == ["algorithm", "mode", "options"])
    #expect(Set(try #require(output["run"] as? [String: Any]).keys) == ["ranges", "workers", "rangeSize"])
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)) == profile)
}

extension ProfileTests {
    @Test("CLI und Profil erhalten alle zulässigen Algorithmus-, Modus- und Filterkombinationen")
    func cliAlgorithms() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.profile.search.algorithm == .gaussian)
        #expect(defaults.profile.search.mode == .direct)
        // Ohne --mode der bevorzugte Weg des Verfahrens.
        #expect(try CLIOptions.parse(["--algo", "brute-force"]).profile.search.mode == .sidePairs)
        #expect(try CLIOptions.parse(["--algo", "euclid"]).profile.search.mode == .sidePairs)
        #expect(try CLIOptions.parse(["--mode", "side-pairs"]).profile.search.mode == .sidePairs)
        #expect(defaults.profile.run.workers == 1)
        #expect(defaults.profile.run.rangeSize == 100_000)
        for algorithm in ["euclid", "brute-force", "gaussian"] {
            for mode in ["direct", "side-pairs"] {
                let algorithmValue = try #require(EulerCore.Algorithm(rawValue: algorithm))
                let modeValue = try #require(EulerCore.Mode(rawValue: mode))
                let path = try #require(EulerCore.Path.find(algorithm: algorithmValue, mode: modeValue))
                // Jede Achse mit jedem Wert einzeln über --option.
                for (key, value) in [("", "")] + path.options.flatMap({ axis in axis.values.map { (axis.key, $0) } }) {
                    let optionArguments = key.isEmpty ? [] : ["--option", "\(key)=\(value)"]
                    let options = try CLIOptions.parse([
                        "--algo", algorithm, "--mode", mode,
                        "--workers", "3", "--range-size", "71"
                    ] + optionArguments)
                    #expect(options.profile.search.algorithm.rawValue == algorithm)
                    #expect(options.profile.search.mode.rawValue == mode)
                    if !key.isEmpty { #expect(options.configuration.options[key] == value) }
                    #expect(options.profile.run.workers == 3)
                    #expect(options.profile.run.rangeSize == 71)
                    #expect(try RunProfileStore.decode(RunProfileStore.encode(options.profile)) == options.profile)
                }
            }
        }
        #expect(throws: ProfileError.self) {
            try CLIOptions.parse(["--algo", "euclid", "--option", "parity=on"])
        }
    }

    @Test("Ungültige CLI-Argumente werden abgelehnt", arguments: [
        ["--workers"], ["--mode"], ["--workers", "0"], ["--range-size", "-1"],
        ["--workers", "abc"], ["--range-size", "999999999999999999999999"],
        ["--algo", "unknown"], ["--mode", "unknown"],
        ["--parity", "odd-stride"],
        ["--algo", "brute-force", "--option", "parity=unknown"], ["--option", "parity"],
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
    #expect(profile.addOns.path.sidePairCapacity == 0)
    profile.addOns.path.sidePairCapacity = 12
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).addOns.path.sidePairCapacity == 12)
    #expect(try CLIOptions.parse(["--side-pair-capacity", "0"]).profile.addOns.path.sidePairCapacity == 0)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--side-pair-capacity", "abc"]) }
    do {
        _ = try CLIOptions.parse(["--side-pair-capacity", "-1"])
        Issue.record("Negative Reservierung in der CLI akzeptiert")
    } catch let error as ProfileError {
        #expect(error.message == EulerCore.Error.invalidSidePairCapacity.localizedDescription)
    }
    profile.addOns.path.sidePairCapacity = -1
    for enabled in [true, false] {
        profile.addOns.enabled = enabled
        #expect(throws: EulerCore.Error.invalidSidePairCapacity) {
            try profile.coreAddOns().validate()
        }
        do {
            try profile.validate()
            Issue.record("Negative Reservierung im Profil akzeptiert")
        } catch let error as ProfileError {
            #expect(error.message == EulerCore.Error.invalidSidePairCapacity.localizedDescription)
        }
    }
    let old = """
    {"name":"Alt","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":100}]}}
    """
    #expect(try RunProfileStore.decode(Data(old.utf8)).addOns.path.sidePairCapacity == 0)
}

@Test("Fähigkeitstabelle und Hinweis auf wirkungslose Add-ons")
func capabilityText() {
    let tsv = CLITable.capabilities(CLIOutputStyle(tsv: true)).split(separator: "\n")
    #expect(tsv.first == "suchweg\tbevorzugt\tprimitiv\tachsen\taddons")
    #expect(tsv.contains("brute-force/direct\tnein\tFilter\tlowerBound=off/on, parity=off/on, residues=off/on\tfilterStatistics"))
    #expect(tsv.contains("gaussian/side-pairs\tnein\tschnell\tmasks=half/all, factors=sieve/trial\ttripletCount,sidePairCapacity,filterStatistics"))
    #expect(tsv.contains("euclid/side-pairs\tja\tschnell\tgenerator=mn/mn-step/berggren\ttripletCount,sidePairCapacity,filterStatistics"))
    let text = CLITable.capabilities(CLIOutputStyle())
    #expect(text.split(separator: "\n").allSatisfy { $0.count <= 80 })
    #expect(text.contains("brute-force/direct        Filter    lowerBound, parity, residues (off/on)"))
    #expect(text.contains("gaussian/direct *") && !text.contains("Standardwerte"))
    #expect(CLITable.capabilities(CLIOutputStyle(level: .verbose)).contains("Standardwerte: "))
    var profile = RunProfile(algorithm: .bruteForce, mode: .direct)
    #expect(CapabilityText.ineffectiveHint(profile) == "wirkungslos bei brute-force/direct: tripletCount")
    profile.addOns.path.sidePairCapacity = 4
    #expect(CapabilityText.ineffectiveHint(profile) == "wirkungslos bei brute-force/direct: tripletCount, sidePairCapacity")
    profile.addOns.enabled = false
    #expect(CapabilityText.ineffectiveHint(profile) == nil)
    #expect(CapabilityText.ineffective(RunProfile(algorithm: .euclid, mode: .sidePairs)).isEmpty)
    // Standard gaussian/direct ohne Hinweis: Reservierung standardmäßig 0.
    #expect(CapabilityText.ineffective(RunProfile()).isEmpty)
}

@Suite("Add-on-Katalog")
struct AddOnCatalogTests {
    @Test("Katalog deckt alle Core-Add-ons in fester Reihenfolge ab")
    func coversCore() {
        #expect(AddOnCatalog.all.map(\.addOn) == EulerCore.AddOn.allCases)
        #expect(Set(AddOnCatalog.all.map(\.cliOption)).count == AddOnCatalog.all.count)
    }

    @Test("JSON-Schlüssel der Blöcke general und path stimmen mit dem Katalog überein")
    func jsonKeysMatch() throws {
        let encoded = try RunProfileStore.encode(RunProfile())
        let output = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        let block = try #require(output["addOns"] as? [String: Any])
        #expect(Set(try #require(block["general"] as? [String: Any]).keys) == Set(AddOnCatalog.general.map(\.addOn.rawValue)))
        #expect(Set(try #require(block["path"] as? [String: Any]).keys) == Set(AddOnCatalog.path.map(\.addOn.rawValue)))
    }

    @Test("Jede Katalog-Option wird von der CLI gelesen und überschreibt das Profil", arguments: AddOnCatalog.all.map(\.cliOption))
    func cliOptionsParse(option: String) throws {
        let descriptor = try #require(AddOnCatalog.descriptor(cliOption: option))
        let defaults = RunProfile.AddOns()
        switch descriptor.kind {
        case .toggle(let keyPath):
            let value = !defaults[keyPath: keyPath]
            let parsed = try CLIOptions.parse([option, value ? "on" : "off"])
            #expect(parsed.profile.addOns[keyPath: keyPath] == value)
            #expect(throws: ProfileError.self) { try CLIOptions.parse([option, "maybe"]) }
        case .count(let keyPath):
            let parsed = try CLIOptions.parse([option, "9"])
            #expect(parsed.profile.addOns[keyPath: keyPath] == 9)
            #expect(throws: ProfileError.self) { try CLIOptions.parse([option, "-1"]) }
        }
    }

    @Test("Übersichtstexte aus dem Katalog")
    func texts() {
        let addOns = RunProfile.AddOns()
        #expect(AddOnCatalog.summary(AddOnCatalog.general, in: addOns) == "Abbruch an, Fortschritt an, Signposts aus")
        #expect(AddOnCatalog.summary(AddOnCatalog.path, in: addOns) == "Tripelzahl an, Seitenpaar-Reservierung 0, Filterstatistik aus")
    }
}

@Test("Primitivsuche ist fest: Profilfeld und CLI-Schalter gibt es nicht mehr")
func primitiveOnlyRemoved() throws {
    let legacy = #"{"name":"Alt","search":{"algorithm":"brute-force","mode":"direct","primitiveOnly":false},"run":{"ranges":[{"start":1,"end":240}]}}"#
    #expect(throws: (any Error).self) { try RunProfileStore.decode(Data(legacy.utf8)) }
    #expect(throws: (any Error).self) { try CLIOptions.parse(["--ranges", "1-240", "--primitive", "off"]) }
}

@Test("Automatik begrenzt Brute-Force-Pakete nach der höchsten gewählten Kante")
func bruteForceLimit() throws {
    #expect(PackageTuning.bruteForceLimit(upperEdge: 1_000_000, debug: true) == 1)
    #expect(PackageTuning.bruteForceLimit(upperEdge: 1_000_000, debug: false) == 100)
    let bruteForce = try EulerCore.Configuration(from: 1, to: 100_000_000, algorithm: .bruteForce,
        mode: .direct, selection: [1...100, 999_901...1_000_000])
    #expect(PackageTuning.limit(for: bruteForce) == PackageTuning.bruteForceLimit(upperEdge: 1_000_000))
    #expect(PackageTuning.limit(for: try EulerCore.Configuration(from: 1, to: 1_000_000, algorithm: .gaussian)) == nil)
}


@Test("Priorität im Profil und in der CLI; Standard wird nicht geschrieben")
func prioritySetting() throws {
    let minimal = #"{"name":"Minimal","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":1,"end":240}]}}"#
    #expect(try RunProfileStore.decode(Data(minimal.utf8)).run.priority == .foreground)
    var profile = RunProfile()
    #expect(!String(decoding: try RunProfileStore.encode(profile), as: UTF8.self).contains("priority"))
    profile.run.priority = .alongside
    #expect(try RunProfileStore.decode(RunProfileStore.encode(profile)).run.priority == .alongside)
    #expect(try profile.configuration().priority == .alongside)
    let invalid = minimal.replacingOccurrences(of: #""end":240}]}"#, with: #""end":240}],"priority":"hoch"}"#)
    #expect(throws: (any Error).self) { try RunProfileStore.decode(Data(invalid.utf8)) }
    #expect(try CLIOptions.parse(["--priority", "idle"]).configuration.priority == .idle)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--priority", "hoch"]) }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try RunProfileStore.save(profile, to: url)
    #expect(try CLIOptions.parse(["--profile", url.path]).configuration.priority == .alongside)
    #expect(try CLIOptions.parse(["--profile", url.path, "--priority", "idle"]).configuration.priority == .idle)
}

@Test("minEdge gehört zum Suchblock; run.minEdge ist ein unbekanntes Feld")
func minEdgeInSearch() throws {
    let profileText = #"{"name":"Neu","search":{"algorithm":"euclid","mode":"side-pairs","minEdge":44},"run":{"ranges":[{"start":100,"end":240}]}}"#
    let profile = try RunProfileStore.decode(Data(profileText.utf8))
    #expect(profile.search.minEdge == 44)
    #expect(try profile.configuration().edges.lowerBound == 44)
    let written = String(decoding: try RunProfileStore.encode(profile), as: UTF8.self)
    let json = try #require(try JSONSerialization.jsonObject(with: Data(written.utf8)) as? [String: Any])
    #expect((json["search"] as? [String: Any])?["minEdge"] as? Int == 44)
    #expect((json["run"] as? [String: Any])?["minEdge"] == nil)
    #expect(try RunProfileStore.decode(Data(written.utf8)) == profile)
    let legacy = #"{"name":"Alt","search":{"algorithm":"euclid","mode":"side-pairs"},"run":{"ranges":[{"start":100,"end":240}],"minEdge":44}}"#
    #expect { try RunProfileStore.decode(Data(legacy.utf8)) } throws: { error in
        error.localizedDescription.contains("'run': minEdge")
    }
    #expect(!String(decoding: try RunProfileStore.encode(RunProfile()), as: UTF8.self).contains("minEdge"))
}

@Test("--continue übernimmt das Grundprofil der Reihe; Bereiche und Ausführung aus den Argumenten")
func continueSeries() async throws {
    #expect(try CLIOptions.parse(["--continue", "3"]).continueSeries == "3")
    #expect(try CLIOptions.parse(["--continue", "3"]).usesStore)
    for conflict in [["--algo", "euclid"], ["--mode", "direct"], ["--option", "parity=on"], ["--min-edge", "5"],
                     ["--profile", "x.json"], ["--check", "1"], ["--series"]] {
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["--continue", "3"] + conflict) }
    }

    let url = temporaryStoreURL()
    defer { removeStore(url) }
    let original = try EulerCore.Configuration(from: 50, to: 500, algorithm: .euclid, options: ["generator": "berggren"],
                                               rangeSize: 100)
    try await StoredSearch(url: url, configuration: original).run(profileName: "Reihe", addOns: .init()) { _ in }
    let series = try #require(try SQLiteStore(url: url).series(String(original.contract.series)))

    // Ohne --ranges: bis zur größten gesicherten Kante, also nichts zu rechnen.
    let gaps = try CLIOptions.parse(["--continue", "1", "--store", url.path, "--priority", "idle"]).continuing(series)
    #expect(gaps.configuration.contract == original.contract)
    #expect(gaps.configuration.edges == 50...500)
    #expect(gaps.configuration.priority == .idle)
    #expect(try StoredSearch(url: url, configuration: gaps.configuration).remaining == nil)

    // Profilname: ohne --name der des jüngsten Suchlaufs der Reihe, mit --name der angegebene.
    let store = try SQLiteStore(url: url)
    let latest = try store.latestSearchProfileName(series: series)
    #expect(latest == "Reihe")
    #expect(try CLIOptions.parse(["--continue", "1"]).continuing(series, profileName: latest).profile.name == "Reihe")
    #expect(try CLIOptions.parse(["--continue", "1", "--name", "Neu"]).continuing(series, profileName: latest).profile.name == "Neu")

    // Mit --ranges und --tune: dieselbe Reihe, neue Bereiche; --workers hat Vorrang.
    let extended = try CLIOptions.parse(["--continue", "1", "--store", url.path, "--ranges", "400-2000", "--tune",
                                         "--workers", "3"], processors: 10).continuing(series, processors: 10)
    #expect(extended.configuration.contract.series == original.contract.series)
    #expect(extended.profile.search.minEdge == 50)
    #expect(extended.configuration.workers == 3)
    #expect(try StoredSearch(url: url, configuration: extended.configuration).missing == [501...2_000])

    // Reihe aus einem früheren Core ohne heutige Optionsachse: nicht still in eine neue Reihe rechnen.
    let legacy = SQLiteStore.Series(id: 9, name: "brute-force/direct parity=off,residues=off ab 1", path: "brute-force/direct",
                                    options: ["parity": "off", "residues": "off"], lowerEdge: 1, ranges: 1, edges: 100, gaps: 0,
                                    upperEdge: 100, bricks: 0, selfCheckedEdges: 0, independentEdges: 0, referenceEdges: 0, externalEdges: 0, mismatchedEdges: 0,
                                    checkCount: 0, leastChecks: 0, mostChecks: 0, damagedRanges: 0)
    #expect(throws: ProfileError.self) { try CLIOptions.parse(["--continue", "9"]).continuing(legacy) }
}

@Test("Restzeit wird grob gerundet und ab einem Jahr in Jahren angegeben")
func remainingEstimate() {
    let german = Locale(identifier: "de_DE")
    #expect(RunDurationFormat.estimate(seconds: 105_361.5 * 3_600, locale: german) == "12 Jahre")
    #expect(RunDurationFormat.estimate(seconds: 65.4, locale: german) == "1min 5s")
    #expect(RunDurationFormat.estimate(seconds: 3 * 86_400 + 5 * 3_600 + 59, locale: german) == "3d 5h")
    #expect(RunDurationFormat.estimate(seconds: 5 * 3_600 + 12 * 60 + 40, locale: german) == "5h 13min")
}

@Test("Grundprofil einer Reihe übernehmen; unbekannte oder anders benannte Reihen lassen das Profil unverändert")
func continueSeriesProfile() throws {
    let base = try EulerCore.Configuration(from: 50, to: 2_000, algorithm: .bruteForce, mode: .direct,
                                           options: ["parity": "on"])
    let contract = base.contract
    var profile = RunProfile()
    try profile.continueSeries(path: contract.path, options: contract.options, minEdge: 50, series: contract.series,
                               ranges: [.init(start: 50, end: 2_000)])
    #expect(profile.search.algorithm == .bruteForce && profile.search.mode == .direct && profile.search.minEdge == 50)
    #expect(try profile.configuration().contract.series == contract.series)

    let before = profile
    #expect(throws: ProfileError.self) {
        try profile.continueSeries(path: "unbekannt/weg", options: [:], minEdge: 1, series: "unbekannt/weg ab 1")
    }
    // Reihe aus der Zeit vor der Achse `lowerBound`: der heutige Core nennt sie anders.
    #expect(throws: ProfileError.self) {
        try profile.continueSeries(path: "brute-force/direct", options: ["parity": "off", "residues": "off"], minEdge: 1,
                                   series: "brute-force/direct parity=off,residues=off ab 1",
                                   ranges: [.init(start: 1, end: 100)])
    }
    #expect(profile == before)
}

@Suite("CLI-Optionstabelle")
struct CLIOptionTableTests {
    @Test("Hilfe passt auf 80 Spalten und nennt jede Option einmal, auch die Add-ons")
    func help() {
        let lines = CLIOptionTable.help.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines.allSatisfy { $0.count <= CLIOptionTable.width })
        let names = CLIOptionTable.all.map(\.name)
        #expect(Set(names).count == names.count)
        for option in CLIOptionTable.all {
            let start = "  " + (option.short.map { "\($0), " } ?? "") + option.name
            #expect(lines.filter { $0.hasPrefix(start + " ") || $0 == start }.count == 1, "\(option.name)")
        }
        #expect(AddOnCatalog.all.allSatisfy { names.contains($0.cliOption) })
    }

    @Test("Vervollständigung kommt aus derselben Tabelle")
    func completion() {
        let specifications = ZshCompletion.specifications
        #expect(specifications.count == CLIOptionTable.all.count + CLIOptionTable.all.compactMap(\.short).count)
        #expect(specifications.contains("-q[nur Ergebnis, Ziegelzahl, Dauer, Fehler]"))
        #expect(specifications.contains("(- *)--help[diese Hilfe]"))
        #expect(specifications.contains("--store[Datenbank, ohne Pfad die zentrale]::Datei.sqlite:_files -g '*.sqlite'"))
        #expect(specifications.contains { $0.hasPrefix("*--option[") && $0.contains("parity=on") })
        #expect(specifications.allSatisfy { spec in
            let summary = spec.drop { $0 != "[" }.dropFirst().prefix { $0 != "]" }
            return !summary.contains(":")
        })
    }

    @Test("Unbekannte Option und freies Argument werden benannt")
    func unknown() {
        let cases = [(["--foo"], "Unbekannte Option: --foo"),
                     (["--algo", "euclid", "--foo", "1"], "Unbekannte Option: --foo"),
                     (["1000"], "Unerwartetes Argument: 1000")]
        for (arguments, message) in cases {
            let error = #expect(throws: ProfileError.self) { try CLIOptions.parse(arguments) }
            #expect(error?.message == message)
        }
    }
}

@Suite("CLI-Tabellen und Ausgabestufen")
struct CLITableTests {
    @Test("Menschen: ausgerichtet, deutsche Zahlen, letzte Spalte gekürzt; TSV: Schlüssel, Tabulator, Punkt")
    func forms() {
        var table = CLITable(columns: [.init(title: "Nr.", key: "id", trailing: true), .init(title: "Dauer", key: "dauer_s", trailing: true),
                                       .init(title: "Anteil", key: "anteil", trailing: true), .init(title: "Reihe", key: "reihe")])
        table.rows = [[.int(1_234), .seconds(1.5), .share(0.25), .text("euclid/side-pairs generator=mn")],
                      [.int(7), .seconds(0.0123), .empty, .text("a\tb")]]
        // Prozentwerte nutzen ein schmales geschütztes Leerzeichen; für den Vergleich normalisiert.
        let human = table.render(tsv: false).replacingOccurrences(of: "\u{202F}", with: " ")
            .replacingOccurrences(of: "\u{00A0}", with: " ").split(separator: "\n").map(String.init)
        #expect(human[0] == "  Nr.   Dauer  Anteil  Reihe")
        #expect(human[1].hasPrefix("1.234  1,500s    25 %  euclid"))
        #expect(table.render(tsv: false, width: 30).split(separator: "\n").allSatisfy { $0.count <= 30 })
        let tsv = table.render(tsv: true).split(separator: "\n").map(String.init)
        #expect(tsv == ["id\tdauer_s\tanteil\treihe", "1234\t1.500\t0.25\teuclid/side-pairs generator=mn", "7\t0.012\t\ta b"])
    }

    @Test("-q, -v und --tsv: Stufen schließen sich aus, --tsv lässt Begleittext weg")
    func levels() throws {
        #expect(try CLIOptions.parse(["-q"]).output == CLIOutputStyle(level: .quiet))
        #expect(try CLIOptions.parse(["--verbose"]).output.isVerbose)
        let tsv = try CLIOptions.parse(["--tsv", "-v"]).output
        #expect(tsv.tsv && tsv.isVerbose && !tsv.showsChatter)
        #expect(throws: ProfileError.self) { try CLIOptions.parse(["-q", "-v"]) }
        #expect(CLIOutputStyle().showsChatter && !CLIOutputStyle(level: .quiet).showsChatter)
    }
}
