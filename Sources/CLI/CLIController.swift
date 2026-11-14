//
//  CLIController.swift
//  EulerZiegel
//

import EulerZiegelCore
import Foundation

struct CLIController {
	static func run() -> Int {
		let arguments = Array(CommandLine.arguments.dropFirst())
		let options: CLIOptions
		do {
			options = try CLIOptions.parse(arguments)
		} catch {
			let message = "Fehler: \(error.localizedDescription)\n"
			FileHandle.standardError.write(Data(message.utf8))
			print(
				"Verwendung: eulerziegel [--start <Int>] [--end <Int>] "
					+ "[--strategy euclid|brute-force] [--parity none|odd-stride] [--all]\n"
					+ "oder: eulerziegel --profile <Datei.json> [--all]"
			)
			return 2
		}

		let clock = ContinuousClock()
        let started = clock.now
        let result = EulerCore.runScanWithCounts(
            from: options.start,
            to: options.end,
            strategy: options.strategy
        )
        let duration = started.duration(to: clock.now)
        let bricks = result.bricks

		print("Profil: \(options.profile.name)")
		print("Bereich: \(options.start)...\(options.end)")
		print("Strategie: \(options.strategyName)")
        if let tripletCount = result.tripletCount {
            print("Tripel: \(tripletCount)")
        }
		print("Euler-Bricks: \(bricks.count)")
		print("Dauer: \(duration)")
		let displayedBricks = options.showAll ? bricks[...] : bricks.prefix(3)
		for brick in displayedBricks {
			print("  \(brick)")
		}

		return 0
	}
}
