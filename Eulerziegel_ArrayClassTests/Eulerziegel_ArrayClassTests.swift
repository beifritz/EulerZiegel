//
//  Eulerziegel_ArrayClassTests.swift
//  Eulerziegel_ArrayClassTests
//
//  Created by Fritz Chen on 07.08.25.
//

import Testing

struct Eulerziegel_ArrayClassTests {
    
    @Test("Class Side - Operators")
    func testClassSideOperators() async throws {
        
        let data = [
            (-1, -1),
            (-1, -2),
            (-1,  3),
            ( 0, -1),
            ( 0,  0),
            ( 0,  1),
            ( 1,  1),
            ( 1,  7),
            ( 1,  5),
            ( 5,  2),
            ( 6,  8),
        ]
        
        let unsortSides = data.map({Side(side: $0.0, scalar: abs($0.1) == 1)})
        let sortDown = unsortSides.sorted(by: >)
        let sortUp = unsortSides.sorted(by: <)

        for arr in ["Unsort": unsortSides, "SortDown" : sortDown, "SortUp" : sortUp] {
            print(arr.key, ":\t", String(repeating: "*", count: 10))
            for side in arr.value {
                print(side)
            }
        }
        
        let a = Side(side: 5, scalar: false)
        let b = Side(side: 3, scalar: false)
        
        #expect((a == b) == false, "==: \(a) : \(b)")
        #expect((a != b) == true , "!=: \(a) : \(b)")
        #expect((a ~= b) == false, "~=: \(a) : \(b)")
        #expect((a  < b) == false, " <: \(a) : \(b)")
        #expect((a  > b) == true , " >: \(a) : \(b)")

        #expect(unsortSides.contains(a) == true , "contains: \(a) : \(b)")
        #expect(unsortSides.contains(b) == false, "contains: \(a) : \(b)")

        
    }
    
    @Test("Class Side - BinaryInteger")
    func testClassSideBinaryInteger() async throws {
       
        _ = Side(side: 40, scalar: true)
        _ = Side(side: 4, scalar: false)
        
    }
}
