//
//  Global.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 03.09.25.
//

typealias GanzZahl = Int
typealias KommaZahl = Double

protocol DataBase: CustomStringConvertible {
	associatedtype Element
	associatedtype Elements
	var elements: Elements { get }
	mutating func reset()
	mutating func add(_: Element)

}
