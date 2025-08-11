//
//  Bricks.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 08.08.25.
//

import Foundation

class Bricks: CustomStringConvertible {
    
    private var _data = Set<Brick>()
    
    var description: String {
        let (p ,s) = (
           _data.count(where: {$0.scalar == 1}),
           _data.count(where: {$0.scalar >= 2})
        )
        
        let txt = "\(type(of: self))(Primitive: %@, Scalare: %@)"
        let result = String(format: txt, p.frm, s.frm)
        
        return result
    }
    
    func get(showScalars: Bool) -> [Brick] {
        if showScalars {
            return _data.sorted()
        } else {
            return _data.filter({$0.scalar.isScalar == false})
        }
    }
    
    func add(_ brick: Brick) {
        _data.insert(brick)
    }
    
//    func calc(_ bricks: [Brick]) {
//        for brick in bricks {
//            self.add(brick)
//        }
//    }
    
}
