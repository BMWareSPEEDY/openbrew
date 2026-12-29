import Foundation

struct Package: Identifiable, Hashable, Codable, Sendable {
    let id: String           // = token
    let token: String        // Homebrew identifier (e.g. "visual-studio-code")
    let name: String         // Display name (e.g. "Visual Studio Code")
    let desc: String         // One-line description
    let homepage: String     // Package homepage URL
    let version: String      // Latest available version
    let kind: PackageKind    // .cask or .formula
    let searchContent: String // Pre-calculated for fast search
    let appNames: [String]?   // List of .app names for icon resolution
    let dependencies: [String]?
    
    nonisolated init(id: String, token: String, name: String, desc: String, homepage: String, version: String, kind: PackageKind, appNames: [String]? = nil, dependencies: [String]? = nil) {
        self.id = id
        self.token = token
        self.name = name
        self.desc = desc
        self.homepage = homepage
        self.version = version
        self.kind = kind
        self.appNames = appNames
        self.dependencies = dependencies
        self.searchContent = "\(name) \(token) \(desc)".lowercased()
    }
}

enum PackageKind: String, Codable {
    case cask
    case formula
}
