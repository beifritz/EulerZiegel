//
//  CLIController.swift
//  EulerZiegel
//

import EulerZiegelCore
import Foundation

struct CLIController {
	static func run() async -> Int {
		let arguments = Array(CommandLine.arguments.dropFirst())
		let options: CLIOptions
		do {
			options = try CLIOptions.parse(arguments)
		} catch {
			let message = "Fehler: \(error.localizedDescription)\n"
			FileHandle.standardError.write(Data(message.utf8))
			print(
				"Verwendung: eulerziegel [--start <Int>] [--end <Int>] "
					+ "[--algo euclid|brute-force] [--mode direct|side-pairs] [--parity none|odd-stride] [--all]\n"
					+ "[--filters none|parity|residues|parity,residues]\n"
                    + "[--workers <Int>] [--range-size <Int>]\n"
                    + "oder: eulerziegel --profile <Datei.json> [--all]"
			)
			return 2
		}

		let clock = ContinuousClock()
        let started = clock.now
        let result: BrickScanResult
        do {
            result = try await EulerCore.search(options.profile.configuration())
        } catch is CancellationError {
            FileHandle.standardError.write(Data("Suche abgebrochen.\n".utf8))
            return 130
        } catch {
            FileHandle.standardError.write(Data("Fehler: \(error.localizedDescription)\n".utf8))
            return 2
        }
        let duration = started.duration(to: clock.now)
        let bricks = result.bricks

		print("Profil: \(options.profile.name)")
		print("Bereich: \(options.start)...\(options.end)")
		print("Strategie: \(options.strategyName)")
        print("Worker: \(options.profile.workers)")
        if options.profile.mode == .sidePairs {
            print("Bereichsgröße: \(options.profile.rangeSize)")
        } else {
            print("Bereichsgröße: nicht verwendet (Referenzsuche)")
        }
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
