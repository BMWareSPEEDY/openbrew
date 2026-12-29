import Foundation

struct OutdatedPackage: Identifiable, Codable, Sendable {
    let id: String           // = name
    let name: String
    let installedVersions: [String]
    let currentVersion: String
    let kind: PackageKind
    
    enum CodingKeys: String, CodingKey {
        case name
        case installedVersions = "installed_versions"
        case currentVersion = "current_version"
        case kind
    }
    
    nonisolated init(name: String, installedVersions: [String], currentVersion: String, kind: PackageKind) {
        self.id = name
        self.name = name
        self.installedVersions = installedVersions
        self.currentVersion = currentVersion
        self.kind = kind
    }
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = try container.decode(String.self, forKey: .name)
        self.id = name
        self.name = name
        self.installedVersions = try container.decode([String].self, forKey: .installedVersions)
        self.currentVersion = try container.decode(String.self, forKey: .currentVersion)
        self.kind = try container.decode(PackageKind.self, forKey: .kind)
    }
}
