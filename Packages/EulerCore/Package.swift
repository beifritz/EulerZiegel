// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
	name: "EulerCore",
	platforms: [
		.macOS(.v13)
	],
	products: [
		// Products define the executables and libraries a package produces, making them visible to other packages.
		.library(
			name: "EulerCore",
			targets: ["EulerCore"]
		),
	],
	targets: [
		.target(
			name: "EulerCore",
			dependencies: [],
			path: "Sources",
			swiftSettings: [
				.enableExperimentalFeature("StrictConcurrency"),
				.define("DEBUG", .when(configuration: .debug)),
			]
		),
		.testTarget(
			name: "EulerCoreTests",
			dependencies: ["EulerCore"],
			path: "Tests"
		),
	]
)
