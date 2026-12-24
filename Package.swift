// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "GoluPet",
    platforms: [.macOS(.v13)],
    targets: [.executableTarget(name: "GoluPet", path: "Sources/GoluPet")]
)
