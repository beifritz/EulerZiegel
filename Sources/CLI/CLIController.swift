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
					+ "[--strategy euclid|brute-force|side-pair] [--parity none|odd-stride] [--all]\n"
					+ "[--generator mn|brute-force] [--filters none|parity|residues|parity,residues]\n"
                    + "[--workers <Int>] [--range-size <Int>]\n"
                    + "oder: eulerziegel --profile <Datei.json> [--all]"
			)
			return 2
		}

		let clock = ContinuousClock()
        let started = clock.now
        let result: BrickScanResult
        do {
            guard options.end <= EulerCore.maximumEdge else {
                throw ProfileError(message: "Die maximale Kante ist \(EulerCore.maximumEdge).")
            }
            let parallel = try options.profile.parallelConfiguration()

            result = try await EulerCore.runScanWithCountsAsync(
                from: options.start,
                to: options.end,
                algorithm: options.algorithm,
                parallel: parallel
            )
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
        if options.profile.strategy == .sidePair {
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
