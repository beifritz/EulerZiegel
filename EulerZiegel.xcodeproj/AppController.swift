import Foundation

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
	}

	static func run() -> Int {
		var cfg = Config()
		let args = Array(CommandLine.arguments.dropFirst())
		var i = 0
		func needValue(_ flag: String) -> String? {
			guard i + 1 < args.count else { return nil }
			i += 1
			return args[i]
		}

		while i < args.count {
			let a = args[i]
			switch a {
			case "--help", "-h": cfg.showHelp = true
			case "--end", "-e":
				guard let s = needValue(a), let v = Int(s), v > 0 else { return usage(error: "Ungültiger Wert für \(a)") }
				cfg.end = v
			case "--delta", "-d":
				guard let s = needValue(a), let v = Int(s), v > 0 else { return usage(error: "Ungültiger Wert für \(a)") }
				cfg.delta = v
			case "--all": cfg.onlyPrimitive = false
			case "--primitive": cfg.onlyPrimitive = true
			case "--verbose", "-v": cfg.verbose = true
			case "--json": cfg.json = true
			case "--time": cfg.time = true
			case "--alg":
				guard let s = needValue(a) else { return usage(error: "Fehlender Wert für --alg") }
				cfg.alg = s.lowercased()
			default:
				return usage(error: "Unbekanntes Argument: \(a)")
			}
			i += 1
		}

		if cfg.showHelp { return usage() }
		if cfg.alg != "mn" && cfg.alg != "ij" { return usage(error: "--alg unterstützt nur 'mn' oder 'ij'") }

		// Timing helpers
		func now() -> DispatchTime { .now() }
		func ms(_ start: DispatchTime) -> Double { Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000 }

		let iteratorAlg: TripletIterator.Algorithmus = (cfg.alg == "ij") ? .alternative : .euclidean
		let ez = EulerZiegel(cfg.end)
		var tTrip: Double = 0, tScal: Double = 0, tBrick: Double = 0

		if cfg.time { let t = now(); ez.calcTriplets(von: 1, bis: cfg.end, delta: cfg.delta, onlyPrimitive: cfg.onlyPrimitive, alg: iteratorAlg); tTrip = ms(t) }
		else { ez.calcTriplets(von: 1, bis: cfg.end, delta: cfg.delta, onlyPrimitive: cfg.onlyPrimitive, alg: iteratorAlg) }

		if cfg.time { let t = now(); ez.calcScalars(); tScal = ms(t) } else { ez.calcScalars() }
		if cfg.time { let t = now(); ez.calcBricks(); tBrick = ms(t) } else { ez.calcBricks() }

		let tripCount = ez.triplets.count
		let blockCount = ez.blocks.count
		let brickCount = ez.bricks.count

		if cfg.json {
			var payload: [String: Any] = [
				"end": cfg.end,
				"delta": cfg.delta,
				"onlyPrimitive": cfg.onlyPrimitive,
				"counts": ["triplets": tripCount, "blocks": blockCount, "bricks": brickCount]
			]
			if cfg.time { payload["timingsMs"] = ["triplets": tTrip, "scalars": tScal, "bricks": tBrick] }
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
			if cfg.time { print(String(format: "timings: triplets=%.2fms scalars=%.2fms bricks=%.2fms", tTrip, tScal, tBrick)) }
			print("counts: triplets=\(tripCount) blocks=\(blockCount) bricks=\(brickCount)")
			if cfg.verbose {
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
  -e, --end <Int>         Obergrenze (Default 10000)
  -d, --delta <Int>       Schrittweite (Default 1)
      --all               Nicht nur primitive Tripel
      --primitive         Nur primitive Tripel (Default)
  -v, --verbose           Mehr Ausgaben (Beispiele)
      --json              JSON-Ausgabe
      --time              Zeitmessung der Phasen
      --alg <mn>          Algorithmus (aktuell nur 'mn')
  -h, --help              Diese Hilfe
""")
		return error == nil ? 0 : 2
	}
}

