//
//  CLIOptions.swift
//  EulerZiegel
//

import Foundation
import EulerZiegelCore

struct CLIOptions {
    let start: Int
    let end: Int
    let strategy: BrickSearchStrategy
    let strategyName: String
    let showAll: Bool

    static func parse(_ arguments: [String]) -> CLIOptions? {
        var start = 1
        var end = 100
        var strategyName = "euclid"
        var parityName = "odd-stride"
        var showAll = false
        var index = 0

        while index < arguments.count {
            if arguments[index] == "--all" {
                showAll = true
                index += 1
                continue
            }

            guard index + 1 < arguments.count else { return nil }
            let value = arguments[index + 1]

            switch arguments[index] {
            case "--start":
                guard let parsed = Int(value) else { return nil }
                start = parsed
            case "--end":
                guard let parsed = Int(value) else { return nil }
                end = parsed
            case "--strategy":
                guard value == "euclid" || value == "brute-force" else { return nil }
                strategyName = value
            case "--parity":
                guard value == "none" || value == "odd-stride" else { return nil }
                parityName = value
            default:
                return nil
            }
            index += 2
        }

        guard start > 0, end >= start else { return nil }
        let parity: BruteForceParityStrategy = parityName == "none" ? .none : .oddStride
        let strategy: BrickSearchStrategy = strategyName == "euclid"
            ? .euclid
            : .bruteForce(parity: parity)
        return CLIOptions(
            start: start,
            end: end,
            strategy: strategy,
            strategyName: strategyName == "euclid"
                ? "euclid"
                : "brute-force/\(parityName)",
            showAll: showAll
        )
    }
}
