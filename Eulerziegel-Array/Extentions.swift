//
//  Extentions.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 31.07.25.
//

import Foundation

extension KommaZahl {
    var isInt: Bool { floor(self) == self }
}

extension GanzZahl {

    var frm: String {

        let formatter = NumberFormatter()
        formatter.groupingSeparator = "_"
        //formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        
        return formatter.string(for: self) ?? "\(self)"
    }

}
