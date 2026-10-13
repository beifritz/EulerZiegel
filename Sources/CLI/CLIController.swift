//
//  CLIController.swift
//  EulerZiegel
//

import Foundation
import EulerZiegelCore

struct CLIController {
    static func run() -> Int {
        let arguments = Array(CommandLine.arguments.dropFirst())
        guard let options = CLIOptions.parse(arguments) else {
            print("Verwendung: eulerziegel [--start <Int>] [--end <Int>]")
            return 2
        }

        let triplets = EulerCore.generateTriplets(from: options.start, to: options.end)
        let bricks = EulerCore.runScan(from: options.start, to: options.end)

        print("Bereich: \(options.start)...\(options.end)")
        print("Tripel: \(triplets.count)")
        print("Euler-Bricks: \(bricks.count)")
        for brick in bricks.prefix(3) {
            print("  \(brick)")
        }

        return 0
    }
}
