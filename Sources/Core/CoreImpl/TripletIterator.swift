//
//  TripletIterator.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  TripletIterator.swift
//  CoreImpl
//

/// Interner Iterator zur Generierung pythagoräischer Tripel (nicht Teil der Public-API).
/// Beinhaltet experimentelle Traversal-Strategien; kann sich ändern.

import Foundation

fileprivate extension Bool {
    func toInt<T>() -> T where T: BinaryInteger { T(self ? 1 : 0) }
}

fileprivate extension BinaryInteger {
    var isOdd: Bool { (self & 1) == 1 }
}

struct TripletIterator: Sequence, IteratorProtocol {
    enum Algorithmus: String, CaseIterable, CustomStringConvertible {
        case euclidean = "mn"
        case alternative = "ij"
        var parameterStart: Int { self == .euclidean ? 1 : 1 }
        var minimumStart: Int { self == .euclidean ? 2 : 1 }
        var scalingDivisor: Int { self == .euclidean ? 4 : 8 }
        var parameterNames: (larger: String, smaller: String) { self == .euclidean ? ("m","n") : ("i","j") }
        var description: String { self == .euclidean ? "Euklids Formel (m,n)" : "Alternative Parametrisierung (i,j)" }
        var formula: String { self == .euclidean ? "u=m²-n², v=2mn, w=m²+n²" : "experimentell: abgebildet auf (m,n)" }
        func validateParameters(larger: Int, smaller: Int) -> Bool {
            guard larger > 0 && smaller >= 0 else { return false }
            return larger > smaller && smaller >= parameterStart && larger >= minimumStart
        }
    }

    private var current: ParameterPosition
    private let end: ParameterPosition
    private let delta: Int
    private let alg: Algorithmus

    private struct ParameterPosition: Comparable {
        var majorParameter: Int
        var minorParameter: Int
        private(set) var flattenedIndex: Int
        var m: Int { get { majorParameter } set { majorParameter = newValue; updateFlattenedIndex() } }
        var n: Int { get { minorParameter } set { minorParameter = newValue; updateFlattenedIndex() } }
        var fln: Int { flattenedIndex }
        init(major: Int, minor: Int) {
            precondition(major > 0)
            precondition(minor >= 0)
            precondition(major > minor)
            self.majorParameter = major
            self.minorParameter = minor
            self.flattenedIndex = Self.calculateFlattenedIndex(major: major, minor: minor)
        }
        init(m: Int, n: Int) { self.init(major: m, minor: n) }
        init(fromFlattenedIndex flatIndex: Int) {
            let (major, minor) = Self.parametersFromFlattenedIndex(flatIndex)
            self.init(major: major, minor: minor)
        }
        init(_ flatIndex: Int) { self.init(fromFlattenedIndex: flatIndex) }
        mutating func advance(majorDelta: Int, minorStart: Int) {
            precondition(majorDelta > 0)
            precondition(minorStart >= 0)
            minorParameter += 1
            if majorParameter <= minorParameter {
                majorParameter += majorDelta
                minorParameter = minorStart
            }
            updateFlattenedIndex()
        }
        mutating func inc(_ majorDelta: Int, _ minorStart: Int) { advance(majorDelta: majorDelta, minorStart: minorStart) }
        private mutating func updateFlattenedIndex() { flattenedIndex = Self.calculateFlattenedIndex(major: majorParameter, minor: minorParameter) }
        private static func calculateFlattenedIndex(major: Int, minor: Int) -> Int { major * (major - 1) / 2 + minor }
        private static func parametersFromFlattenedIndex(_ flatIndex: Int) -> (major: Int, minor: Int) {
            let doubleIndex = Double(flatIndex)
            let majorDouble = (1 + (1 + 8 * doubleIndex).squareRoot()) / 2
            let major = Int(majorDouble.rounded(.down))
            let triangularMajor = major * (major - 1) / 2
            let minor = flatIndex - triangularMajor
            return (major, minor)
        }
        static func < (lhs: ParameterPosition, rhs: ParameterPosition) -> Bool { lhs.flattenedIndex < rhs.flattenedIndex }
        static func == (lhs: ParameterPosition, rhs: ParameterPosition) -> Bool { lhs.flattenedIndex == rhs.flattenedIndex }
    }

    init(start s: Int = 1, end e: Int, delta: Int = 1, alg: Algorithmus = .euclidean) {
        precondition(s > 0)
        precondition(e >= s)
        precondition(delta > 0)
        let start = Swift.max(s / alg.scalingDivisor, alg.minimumStart)
        let end = Swift.max(e / alg.scalingDivisor, alg.minimumStart)
        self.alg = alg
        self.end = ParameterPosition(fromFlattenedIndex: end)
        self.current = ParameterPosition(fromFlattenedIndex: start)
        self.delta = delta
    }

    private func algorithm() -> (u: Int, v: Int, w: Int) {
        let pair = (current.m, current.n)
        switch alg {
        case .euclidean: return euclideanFormula(m: pair.0, n: pair.1)
        case .alternative: return euclideanFormula(m: pair.0, n: pair.1)
        }
    }

    private func euclideanFormula(m: Int, n: Int) -> (u: Int, v: Int, w: Int) {
        let m2 = m * m
        let n2 = n * n
        let twoMN = 2 * m * n
        return (m2 - n2, twoMN, m2 + n2)
    }

    private func validatePythagoreanTriplet(_ t: (u: Int, v: Int, w: Int)) -> Bool {
        let u2 = t.u * t.u, v2 = t.v * t.v, w2 = t.w * t.w
        return u2 + v2 == w2
    }

    private func normalizeTriplet(_ t: (u: Int, v: Int, w: Int)) -> (u: Int, v: Int, w: Int) {
        let sortedUV = t.u <= t.v ? (t.u, t.v) : (t.v, t.u)
        return (sortedUV.0, sortedUV.1, t.w)
    }

    mutating func next() -> (u: Int, v: Int, w: Int)? {
        defer { current.advance(majorDelta: delta, minorStart: alg.parameterStart) }
        guard current <= end else { return nil }
        let triplet = algorithm()
        #if DEBUG
        assert(validatePythagoreanTriplet(triplet))
        #endif
        return normalizeTriplet(triplet)
    }
}

#if canImport(Playgrounds)
import Playgrounds
#Playground {
    print("=== Pythagoräische Tripel Generator ===\n")
    let mnTriplets = TripletIterator(start: 20, end: 100, delta: 1, alg: .euclidean)
    let mnArray = mnTriplets.map { u, v, w in Triplet(a: u, b: v, c: w) }.sorted { ($0.a,$0.b,$0.c) < ($1.a,$1.b,$1.c) }
    for (index, triplet) in mnArray.prefix(5).enumerated() {
        print("  \(index + 1). \(triplet)")
    }
}
#endif
