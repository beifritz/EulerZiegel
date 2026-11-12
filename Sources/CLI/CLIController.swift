//
//  CLIController.swift
//  EulerZiegel
//

import Foundation
import EulerZiegelCore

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
        var bricks: [Brick] = []
        let duration = clock.measure {
            bricks = EulerCore.runScan(
                from: options.start,
                to: options.end,
                strategy: options.strategy
            )
        }

        print("Profil: \(options.profile.name)")
        print("Bereich: \(options.start)...\(options.end)")
        print("Strategie: \(options.strategyName)")
        if case .euclid = options.strategy {
            let triplets = EulerCore.generateTriplets(from: options.start, to: options.end)
            print("Tripel: \(triplets.count)")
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
