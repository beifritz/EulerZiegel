// CLIOptions.swift
// Ausgelagerte Argumentverarbeitung mit ArgumentParser

import Foundation
import ArgumentParser

struct CLIOptions: ParsableArguments {
    @Option(name: [.customShort("e"), .long], help: "Globale Obergrenze (Default 10000)")
    var end: Int?

    @Option(name: [.customShort("d"), .long], help: "Schrittweite (Default 1)")
    var delta: Int?

    @Option(name: .customLong("limit-a"), help: "Grenze für Kante a")
    var limitA: Int?

    @Option(name: .customLong("limit-b"), help: "Grenze für Kante b")
    var limitB: Int?

    @Option(name: .customLong("limit-c"), help: "Grenze für Kante c")
    var limitC: Int?

    @Option(name: .customLong("limit-hyp"), help: "Grenze für Hypotenuse")
    var limitHyp: Int?

    @Flag(name: .long, help: "Nicht nur primitive Tripel")
    var all: Bool = false

    @Flag(name: .long, help: "Nur primitive Tripel")
    var primitive: Bool = false

    @Flag(name: [.customShort("v"), .long], help: "Mehr Ausgaben (Beispiele)")
    var verbose: Bool = false

    @Flag(name: .long, help: "JSON-Ausgabe")
    var json: Bool = false

    @Flag(name: .long, help: "Zeitmessung der Phasen")
    var time: Bool = false

    @Flag(name: .long, help: "Alias zu --time")
    var bench: Bool = false

    @Flag(name: .long, help: "Nur Anzahl der Ziegel ausgeben")
    var count: Bool = false

    @Option(name: .long, help: "Algorithmus (mn = euklidisch, ij = alternativ)")
    var alg: String?

    // Optional: Laufzeit-Flag, um CLI-Modus explizit zu aktivieren (falls benötigt)
    @Flag(name: .customLong("cli"), help: "CLI-Modus explizit aktivieren")
    var cliMode: Bool = false
}

extension CLIOptions {
    func apply(to cfg: inout AppController.Config) {
        if let v = end { cfg.end = v }
        if let v = delta { cfg.delta = v }
        cfg.limitA = limitA
        cfg.limitB = limitB
        cfg.limitC = limitC
        cfg.limitHyp = limitHyp
        if all { cfg.onlyPrimitive = false }
        if primitive { cfg.onlyPrimitive = true }
        cfg.verbose = verbose
        cfg.json = json
        cfg.time = time
        cfg.bench = bench
        cfg.countOnly = count
        if let a = alg { cfg.alg = a.lowercased() }
    }
}
