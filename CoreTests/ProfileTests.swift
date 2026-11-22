import Foundation
import Testing
import EulerZiegelCore

@Test func parallelProfileCompatibility() throws {
    let legacy = #"{"version":1,"name":"Alt","start":1,"end":240,"strategy":"euclid","parity":"none"}"#
    let profile = try RunProfileStore.decode(Data(legacy.utf8))
    #expect(profile.workers == 1)
    #expect(profile.rangeSize == 100_000)
    for field in ["workers", "rangeSize"] {
        for value in ["0", "-1", "null", #""falsch""#] {
            let json = String(legacy.dropLast()) + ",\"\(field)\":\(value)}"
            #expect(throws: (any Error).self) { try RunProfileStore.decode(Data(json.utf8)) }
        }
    }
    let configured = RunProfile(name: "Parallel", end: 240, workers: 3, rangeSize: 71)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(configured)) == configured)
    let options = try configured.parallelConfiguration()
    #expect(options.rangeSize == 71)
    #expect(options.maximumConcurrentTasks == 3)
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
    #expect(try model.makeProfile() == profile)
    #expect(try RunProfileStore.decode(RunProfileStore.encode(model.makeProfile())) == profile)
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
        let profile = RunProfile(name: "Vergleich", start: 1, end: 240, strategy: .bruteForce, parity: .none)
        let url = temporaryURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try RunProfileStore.save(profile, to: url)
        #expect(try RunProfileStore.load(from: url) == profile)
        let options = try CLIOptions.parse(["--profile", url.path, "--all"])
        #expect(options.profile == profile)
        #expect(options.showAll)
        #expect(try await EulerCore.runScanAsync(from: options.start, to: options.end, algorithm: options.algorithm)
            == [Brick(a: 44, b: 117, c: 240)])
    }

    @Test("Beispielprofil bleibt kompatibel")
    func exampleProfile() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let profile = try RunProfileStore.load(from: root.appendingPathComponent("Profiles/CoreTests/vergleich.json"))
        #expect(profile.name == "Vergleich bis 1000")
        #expect(profile.start == 1)
        #expect(profile.end == 1000)
        #expect(profile.strategy == .sidePair)
        #expect(profile.generator == .bruteForce)
        #expect(profile.filters == .parity)
        #expect(profile.parity == .oddStride)
    }

    @Test("Ungültige Profile werden zurückgewiesen", arguments: [
        #"{"version":99,"name":"Test","start":1,"end":100,"strategy":"euclid","parity":"none"}"#,
        #"{"version":1,"name":" ","start":1,"end":100,"strategy":"euclid","parity":"none"}"#,
        #"{"version":1,"name":"Test","start":0,"end":100,"strategy":"euclid","parity":"none"}"#,
        #"{"version":1,"name":"Test","start":100,"end":1,"strategy":"euclid","parity":"none"}"#,
        #"{"version":1,"name":"Test","start":1,"end":100,"strategy":"unknown","parity":"none"}"#,
        #"{"version":1,"name":"Test","start":1,"end":100,"strategy":"euclid","parity":"unknown"}"#,
        #"{"version":1,"name":"Test","start":"1","end":100,"strategy":"euclid","parity":"none"}"#,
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

    @Test("Bisherige CLI-Argumente und Standardwerte bleiben erhalten")
    func directArguments() throws {
        let defaults = try CLIOptions.parse([])
        #expect(defaults.start == 1)
        #expect(defaults.end == 100)
        let options = try CLIOptions.parse([
            "--start", "10", "--end", "300", "--strategy", "brute-force", "--parity", "none", "--all"
        ])
        #expect(options.start == 10)
        #expect(options.end == 300)
        #expect(options.strategyName == "brute-force/none")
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
        let profile = RunProfile(name: "GUI", start: 5, end: 240, strategy: .bruteForce, parity: .none)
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

    @Test("GUI-Suche verwendet den bearbeiteten Bereich und das Verfahren")
    @MainActor
    func guiScan() async throws {
        let model = ScanViewModel()
        model.endText = "240"
        model.strategy = .bruteForce
        model.scan()
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while model.isScanning && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!model.isScanning)
        #expect(model.brickCount == 1)
    }
}
