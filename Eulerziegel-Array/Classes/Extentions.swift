//
//  Extentions.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

extension Double {
    var isInt: Bool { floor(self) == self }
}

extension BinaryInteger {

    var frm: String {

        let formatter = NumberFormatter()
        formatter.groupingSeparator = "_"
        //formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        
        return formatter.string(for: self) ?? "\(self)"
    }
    
    var isScalar: Bool {
        self > 1
    }

    func sqrt() -> Double {
        let num = Double(self)
        return _math.sqrt(num)
    }
    
    func sqrt() -> Self {
        let num: Double = sqrt()
        return Self(num)
    }

    func sqrt() -> Bool {
        let num: Double = sqrt()
        return num.isInt
    }

    func sqrt() -> Self? {
        let num: Double = sqrt()
        guard num.isInt else {
            return nil
        }
        return Self(num)
    }
    
}
