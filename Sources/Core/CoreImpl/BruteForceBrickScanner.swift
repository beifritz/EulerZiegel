//
//  BruteForceBrickScanner.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 13.10.26.
//

/// Eine absichtlich direkte Referenzsuche über alle drei Kanten.
///
/// Die Schleifen erzeugen ausschließlich kanonische Kombinationen
/// `a > b > c`. Dadurch entstehen keine Duplikate.
struct BruteForceBrickScanner {
    static func scan(
        from lowerBound: Int,
        to upperBound: Int,
        parityStrategy: BruteForceParityStrategy
    ) -> [Brick] {
        guard lowerBound > 0, lowerBound < upperBound else { return [] }

        var bricks: [Brick] = []

        for a in max(lowerBound + 2, 3)...upperBound {
            guard let aSquare = square(of: a) else { continue }
            let bRange = lowerBound..<a
            let bStep = parityStrategy.isOddStride && a.isOdd ? 2 : 1
            let bStart = bStep == 2
                ? firstEven(in: bRange)
                : bRange.lowerBound

            guard let bStart else { continue }

            for b in stride(from: bStart, to: bRange.upperBound, by: bStep) {
                guard let bSquare = square(of: b) else { continue }
                guard hasIntegralDiagonal(aSquare, bSquare) else { continue }

                let cRange = lowerBound..<b
                let requiresEvenC = parityStrategy.isOddStride && (a.isOdd || b.isOdd)
                let cStep = requiresEvenC ? 2 : 1
                let cStart = requiresEvenC
                    ? firstEven(in: cRange)
                    : cRange.lowerBound

                guard let cStart else { continue }

                for c in stride(
                    from: cStart,
                    to: cRange.upperBound,
                    by: cStep
                ) {
                    guard let cSquare = square(of: c) else { continue }
                    guard hasIntegralDiagonal(aSquare, cSquare) else { continue }
                    guard hasIntegralDiagonal(bSquare, cSquare) else { continue }

                    bricks.append(Brick(a: a, b: b, c: c))
                }
            }
        }

        return bricks
    }

    private static func firstEven(in range: Range<Int>) -> Int? {
        guard !range.isEmpty else { return nil }
        let first = range.lowerBound.isOdd ? range.lowerBound + 1 : range.lowerBound
        return first < range.upperBound ? first : nil
    }

    private static func square(of value: Int) -> Int? {
        let (square, overflow) = value.multipliedReportingOverflow(by: value)
        return overflow ? nil : square
    }

    private static func hasIntegralDiagonal(_ lhsSquare: Int, _ rhsSquare: Int) -> Bool {
        let (sum, sumOverflow) = lhsSquare.addingReportingOverflow(rhsSquare)
        return !sumOverflow && isSquare(sum)
    }
}

private extension BruteForceParityStrategy {
    var isOddStride: Bool {
        if case .oddStride = self { return true }
        return false
    }
}

private extension Int {
    var isOdd: Bool { self & 1 == 1 }
}
