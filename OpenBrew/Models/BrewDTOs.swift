import Foundation

struct BrewInfoV2Response: Decodable, Sendable {
    let formulae: [FormulaInfo]
    let casks: [CaskInfo]
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.formulae = try container.decode([FormulaInfo].self, forKey: .formulae)
        self.casks = try container.decode([CaskInfo].self, forKey: .casks)
    }
    enum CodingKeys: String, CodingKey { case formulae, casks }
}

struct FormulaInfo: Decodable, Sendable {
    let name: String
    let desc: String?
    let homepage: String?
    let versions: FormulaVersions
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.desc = try container.decodeIfPresent(String.self, forKey: .desc)
        self.homepage = try container.decodeIfPresent(String.self, forKey: .homepage)
        self.versions = try container.decode(FormulaVersions.self, forKey: .versions)
    }
    enum CodingKeys: String, CodingKey { case name, desc, homepage, versions }
}

struct FormulaVersions: Decodable, Sendable {
    let stable: String?
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.stable = try container.decodeIfPresent(String.self, forKey: .stable)
    }
    enum CodingKeys: String, CodingKey { case stable }
}

struct CaskInfo: Decodable, Sendable {
    let token: String
    let name: [String]
    let desc: String?
    let homepage: String?
    let version: String?
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.token = try container.decode(String.self, forKey: .token)
        self.name = try container.decode([String].self, forKey: .name)
        self.desc = try container.decodeIfPresent(String.self, forKey: .desc)
        self.homepage = try container.decodeIfPresent(String.self, forKey: .homepage)
        self.version = try container.decodeIfPresent(String.self, forKey: .version)
    }
    enum CodingKeys: String, CodingKey { case token, name, desc, homepage, version }
}

struct BrewOutdatedV2Response: Decodable, Sendable {
    let formulae: [OutdatedFormula]
    let casks: [OutdatedCask]
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.formulae = try container.decode([OutdatedFormula].self, forKey: .formulae)
        self.casks = try container.decode([OutdatedCask].self, forKey: .casks)
    }
    enum CodingKeys: String, CodingKey { case formulae, casks }
}

struct OutdatedFormula: Decodable, Sendable {
    let name: String
    let installed_versions: [String]
    let current_version: String
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.installed_versions = try container.decode([String].self, forKey: .installed_versions)
        self.current_version = try container.decode(String.self, forKey: .current_version)
    }
    enum CodingKeys: String, CodingKey { case name, installed_versions, current_version }
}

struct OutdatedCask: Decodable, Sendable {
    let name: String
    let installed_versions: [String]
    let current_version: String
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.installed_versions = try container.decode([String].self, forKey: .installed_versions)
        self.current_version = try container.decode(String.self, forKey: .current_version)
    }
    enum CodingKeys: String, CodingKey { case name, installed_versions, current_version }
}
