//
//  main.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 13.07.25.
//

import Foundation

let end = 22
let ez = Eulerziegel(m: end)

print("****")
ez.calcBlocks()
for b in ez.blocks {
    print(b)
}

print("****")
ez.calcBricks()
print(ez.bricks)

ez.showCounts()

//for l in erg {
//    print(l)
//}
