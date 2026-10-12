//
//  ScanSkeleton.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  ScanSkeleton.swift
//  CoreImpl
//
//  Minimaler Scan-Skeleton: erzeugt Tripel nach Euklid und bereitet spätere Brick-Bildung vor.
//

import Foundation

struct ScanSkeleton {
    /// Erzeugt Tripel in einem groben A-Bereich, aktuell ohne Brick-Bildung.
    /// - Parameters:
    ///   - aStart: Startwert für a (heuristisch auf m/n-Bereich gemappt)
    ///   - aEnd: Endwert für a
    /// - Returns: Liste der generierten Tripel (derzeit nur zu Diagnosezwecken)
    static func generateTriplets(aStart: Int, aEnd: Int) -> [Triplet] {
        let mStart = max(2, aStart / 4)
        let mEnd = max(mStart, aEnd / 4)
        var result: [Triplet] = []
        var gen = EuclidTripletGenerator(mStart: mStart, mEnd: mEnd, step: 1, nStart: 1)
        while let t = gen.next() { result.append(t) }
        return result
    }
}
