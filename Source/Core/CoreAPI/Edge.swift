//
//  Edge.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 12.10.26.
//


//
//  CoreAPI
//

/// Kante/Edge als einfacher Typalias für Int (vorläufig), bis spezialisierte Struktur benötigt wird.
public typealias Edge = Int

public extension Int {
    /// Vorläufige Hilfseigenschaft: betrachtet den Wert als Skalar (>0).
    var isScalar: Bool { self > 0 }
}
