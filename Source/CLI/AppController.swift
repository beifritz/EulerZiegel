import Foundation
import _Concurrency
import ArgumentParser

struct AppController {
	struct Config {
		var end: Int = 10_000
		var delta: Int = 1
		var onlyPrimitive: Bool = true
		var verbose: Bool = false
		var showHelp: Bool = false
		var json: Bool = false
		var time: Bool = false
		var alg: String = "mn" // values: mn, ij
		
        var limitA: Int? = nil
        var limitB: Int? = nil
        var limitC: Int? = nil
        var limitHyp: Int? = nil
        var countOnly: Bool = false
        var bench: Bool = false // Alias zu --time
	}

	static func run() -> Int {
		var cfg = Config()

		// Parse arguments using ArgumentParser (externalized in CLIOptions)
		let rawArgs = Array(CommandLine.arguments.dropFirst())
		let filteredArgs = rawArgs.filter { !$0.hasPrefix("-D") } // ignore compile-style flags accidentally passed at runtime
		do {
			let opts = try CLIOptions.parse(filteredArgs)
			opts.apply(to: &cfg)
		} catch {
			return usage(error: String(describing: error))
		}

		// Harmonize global end with separate limits if provided
		if let la = cfg.limitA { cfg.end = max(cfg.end, la) }
		if let lb = cfg.limitB { cfg.end = max(cfg.end, lb) }
		if let lc = cfg.limitC { cfg.end = max(cfg.end, lc) }
		if let lh = cfg.limitHyp { cfg.end = max(cfg.end, lh) }

		if cfg.alg != "mn" && cfg.alg != "ij" { return usage(error: "--alg unterstützt nur 'mn' oder 'ij'") }
		
		let iteratorAlg: TripletIterator.Algorithmus = (cfg.alg == "ij") ? .alternative : .euclidean
		let ez = EulerZiegel(cfg.end)
		var tTrip: Double = 0, tScal: Double = 0, tBrick: Double = 0, tTotal: Double = 0

		let useBench = cfg.time || cfg.bench
		let clock = ContinuousClock()
		let totalStart = clock.now

		if useBench {
			let start = clock.now
			ez.calcTriplets(von: 1, bis: cfg.end, delta: cfg.delta, onlyPrimitive: cfg.onlyPrimitive, alg: iteratorAlg)
			tTrip = (clock.now - start).durationSeconds
		} else {
			ez.calcTriplets(von: 1, bis: cfg.end, delta: cfg.delta, onlyPrimitive: cfg.onlyPrimitive, alg: iteratorAlg)
		}

		if useBench {
			let start = clock.now
			ez.calcScalars()
			tScal = (clock.now - start).durationSeconds
		} else {
			ez.calcScalars()
		}

		if useBench {
			let start = clock.now
			ez.calcBricks()
			tBrick = (clock.now - start).durationSeconds
		} else {
			ez.calcBricks()
		}

		if useBench {
			tTotal = (clock.now - totalStart).durationSeconds
		}

		let tripCount = ez.triplets.count
		let blockCount = ez.blocks.count
		let brickCount = ez.bricks.count
		
		if cfg.countOnly && !cfg.json {
			print(brickCount)
			return 0
		}

		if cfg.json {
			var payload: [String: Any] = [
				"end": cfg.end,
				"delta": cfg.delta,
				"onlyPrimitive": cfg.onlyPrimitive,
				"counts": ["triplets": tripCount, "blocks": blockCount, "bricks": brickCount]
			]
			if cfg.limitA != nil || cfg.limitB != nil || cfg.limitC != nil || cfg.limitHyp != nil {
				payload["limits"] = [
					"a": cfg.limitA as Any,
					"b": cfg.limitB as Any,
					"c": cfg.limitC as Any,
					"hyp": cfg.limitHyp as Any
				]
			}
			if useBench { payload["timingsSec"] = ["triplets": tTrip, "scalars": tScal, "bricks": tBrick, "total": tTotal] }
			if cfg.verbose {
				let sampleTrip = Array(ez.triplets.sorted().prefix(5)).map { String(describing: $0) }
				let sampleBricks = Array(ez.bricks.sorted().prefix(3)).map { b in
					"(\(b.edge.a.length),\(b.edge.b.length),\(b.edge.c.length))"
				}
				payload["samples"] = ["triplets": sampleTrip, "bricks": sampleBricks]
			}
			let data = try! JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted])
			if let s = String(data: data, encoding: .utf8) { print(s) }
			return 0
		} else {
			print("end=\(cfg.end) delta=\(cfg.delta) primitive=\(cfg.onlyPrimitive) alg=\(cfg.alg)")
			if useBench { print(String(format: "timings: triplets=%.3fs scalars=%.3fs bricks=%.3fs total=%.3fs", tTrip, tScal, tBrick, tTotal)) }
			print("counts: triplets=\(tripCount) blocks=\(blockCount) bricks=\(brickCount)")
			if cfg.verbose {
				if let la = cfg.limitA, let lb = cfg.limitB, let lc = cfg.limitC, let lh = cfg.limitHyp {
					print("limits: a=\(la) b=\(lb) c=\(lc) hyp=\(lh)")
				}
				print("sample triplets:")
				for t in Array(ez.triplets.sorted().prefix(5)) { print("  \(t)") }
				print("sample bricks:")
				for b in Array(ez.bricks.sorted().prefix(3)) { print("  (\(b.edge.a.length), \(b.edge.b.length), \(b.edge.c.length))") }
			}
			return 0
		}
	}

	@discardableResult
	private static func usage(error: String? = nil) -> Int {
		if let e = error { fputs("Fehler: \(e)\n\n", stderr) }
		print("""
Verwendung: EulerZiegel-cli [Optionen]

Optionen:
  -e, --end <Int>         Globale Obergrenze (Default 10000)
  -d, --delta <Int>       Schrittweite (Default 1)
      --limit-a <Int>     Grenze für Kante a
      --limit-b <Int>     Grenze für Kante b
      --limit-c <Int>     Grenze für Kante c
      --limit-hyp <Int>   Grenze für Hypotenuse
      --all               Nicht nur primitive Tripel
      --primitive         Nur primitive Tripel (Default)
  -v, --verbose           Mehr Ausgaben (Beispiele)
      --json              JSON-Ausgabe
      --time              Zeitmessung der Phasen
      --bench             Alias zu --time
      --count             Nur Anzahl der Ziegel ausgeben
      --alg <mn|ij>       Algorithmus (mn = euklidisch, ij = alternativ)
  -h, --help              Diese Hilfe
""")
		return error == nil ? 0 : 2
	}
}

private extension Duration {
	var durationSeconds: Double {
		let comps = self.components
		return Double(comps.seconds) + Double(comps.attoseconds) / 1e18
	}
}
