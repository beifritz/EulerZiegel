//
//  EulerZiegelCLI.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 22.09.25.
//

import Foundation

@main
struct EulerZiegelCLI {
    static func main() {
        let code = AppController.run()
        exit(Int32(code))
    }
}
