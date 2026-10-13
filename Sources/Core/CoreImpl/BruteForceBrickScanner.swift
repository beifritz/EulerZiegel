//
//  BruteForceBrickScanner.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 13.10.26.
//

/// Eine absichtlich direkte Referenzsuche über alle drei Kanten.
///
/// Die Schleifen erzeugen ausschließlich kanonische Kombinationen
/// `largest > middle > smallest`. Dadurch entstehen keine Duplikate.
struct BruteForceBrickScanner {
    static func scan(
        from lowerBound: Int,
        to upperBound: Int,
        parityStrategy: BruteForceParityStrategy
    ) -> [Brick] {
        guard lowerBound > 0, lowerBound < upperBound else { return [] }

        var bricks: [Brick] = []

        for largest in max(lowerBound + 2, 3)...upperBound {
            let middleRange = lowerBound..<largest
            let middleStep = parityStrategy.isOddStride && largest.isOdd ? 2 : 1
            let middleStart = middleStep == 2
                ? firstEven(in: middleRange)
                : middleRange.lowerBound

            guard let middleStart else { continue }

            for middle in stride(from: middleStart, to: middleRange.upperBound, by: middleStep) {
                guard hasIntegralDiagonal(largest, middle) else { continue }

                let smallestRange = lowerBound..<middle
                let requiresEvenSmallest = parityStrategy.isOddStride
                    && (largest.isOdd || middle.isOdd)
                let smallestStep = requiresEvenSmallest ? 2 : 1
                let smallestStart = requiresEvenSmallest
                    ? firstEven(in: smallestRange)
                    : smallestRange.lowerBound

                guard let smallestStart else { continue }

                for smallest in stride(
                    from: smallestStart,
                    to: smallestRange.upperBound,
                    by: smallestStep
                ) {
                    guard hasIntegralDiagonal(largest, smallest) else { continue }
                    guard hasIntegralDiagonal(middle, smallest) else { continue }

                    bricks.append(Brick(a: largest, b: middle, c: smallest))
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

    private static func hasIntegralDiagonal(_ lhs: Int, _ rhs: Int) -> Bool {
        let (lhsSquare, lhsOverflow) = lhs.multipliedReportingOverflow(by: lhs)
        let (rhsSquare, rhsOverflow) = rhs.multipliedReportingOverflow(by: rhs)
        guard !lhsOverflow, !rhsOverflow else { return false }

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
