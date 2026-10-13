//
//  CLIOptions.swift
//  EulerZiegel
//

import Foundation

struct CLIOptions {
    let start: Int
    let end: Int

    static func parse(_ arguments: [String]) -> CLIOptions? {
        var start = 1
        var end = 100
        var index = 0

        while index < arguments.count {
            guard index + 1 < arguments.count,
                  let value = Int(arguments[index + 1]) else {
                return nil
            }

            switch arguments[index] {
            case "--start":
                start = value
            case "--end":
                end = value
            default:
                return nil
            }
            index += 2
        }

        guard start > 0, end >= start else { return nil }
        return CLIOptions(start: start, end: end)
    }
}
