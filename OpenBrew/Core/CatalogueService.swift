import Foundation

final class CatalogueService: Sendable {
    private let cacheDirectory: URL
    private let casksCacheURL: URL
    private let formulaCacheURL: URL
    private let binaryCacheURL: URL
    
    init() {
        let cachePaths = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        let baseCacheDir = cachePaths[0].appendingPathComponent("OpenBrew", isDirectory: true)
        self.cacheDirectory = baseCacheDir
        self.casksCacheURL = baseCacheDir.appendingPathComponent("casks.json")
        self.formulaCacheURL = baseCacheDir.appendingPathComponent("formula.json")
        self.binaryCacheURL = baseCacheDir.appendingPathComponent("catalogue.bin")
        
        if !FileManager.default.fileExists(atPath: cacheDirectory.path) {
            try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        }
    }
    
    func clearCache() {
        try? FileManager.default.removeItem(at: binaryCacheURL)
        try? FileManager.default.removeItem(at: casksCacheURL)
        try? FileManager.default.removeItem(at: formulaCacheURL)
    }
    
    func loadCatalogue() async throws -> [Package] {
        // Try DB first
        let cached = CatalogueDatabase.shared.fetchAll()
        if !cached.isEmpty {
            return cached
        }
        
        // Fallback to refresh
        return try await refreshCatalogue()
    }
    
    func refreshCatalogue() async throws -> [Package] {
        async let casksData = fetchAndCache(url: URL(string: "https://formulae.brew.sh/api/cask.json")!, destination: casksCacheURL)
        async let formulaData = fetchAndCache(url: URL(string: "https://formulae.brew.sh/api/formula.json")!, destination: formulaCacheURL)
        
        let _ = try await (casksData, formulaData)
        let packages = try await parseCatalogue(casksURL: casksCacheURL, formulaURL: formulaCacheURL)
        
        CatalogueDatabase.shared.savePackages(packages)
        return packages
    }
    
    nonisolated func search(_ query: String, in packages: [Package]) -> [Package] {
        if query.isEmpty { return packages }
        let components = query.lowercased().components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        if components.isEmpty { return packages }
        
        return packages.filter { package in
            let content = package.searchContent
            return components.allSatisfy { content.contains($0) }
        }
    }
    
    private func saveToBinaryCache(_ packages: [Package]) throws {
        let data = try JSONEncoder().encode(packages)
        try data.write(to: binaryCacheURL)
    }
    private func fetchAndCache(url: URL, destination: URL) async throws {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        
        let data: Data
        do {
            let (d, _) = try await URLSession.shared.data(for: request)
            data = d
        } catch {
            // MVP requires 1 automatic retry
            let (d, _) = try await URLSession.shared.data(for: request)
            data = d
        }
        
        try data.write(to: destination)
    }
    
    private func isCacheFresh(url: URL) -> Bool {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let modificationDate = attributes[.modificationDate] as? Date else {
            return false
        }
        return Date().timeIntervalSince(modificationDate) < 24 * 60 * 60
    }
    
    private func parseCatalogue(casksURL: URL, formulaURL: URL) async throws -> [Package] {
        return try await Task.detached {
            let decoder = JSONDecoder()
            
            var packages: [Package] = []
            
            // Handle Casks
            if let casksData = try? Data(contentsOf: casksURL) {
                let caskDTOs = try decoder.decode([CaskDTO].self, from: casksData)
                packages.reserveCapacity(caskDTOs.count)
                for cask in caskDTOs {
                    let name = cask.name.first ?? cask.token
                    
                    // Extract app names from artifacts
                    var appNames: [String] = []
                    if let artifacts = cask.artifacts {
                        for artifact in artifacts {
                            if let apps = artifact.app {
                                appNames.append(contentsOf: apps.map { $0.replacingOccurrences(of: ".app", with: "") })
                            }
                        }
                    }
                    
                    packages.append(Package(
                        id: cask.token,
                        token: cask.token,
                        name: name,
                        desc: cask.desc ?? "",
                        homepage: cask.homepage ?? "",
                        version: cask.version ?? "",
                        kind: .cask,
                        appNames: appNames.isEmpty ? nil : appNames,
                        dependencies: cask.depends_on?.formula
                    ))
                }
            }
            
            // Handle Formulae
            if let formulaData = try? Data(contentsOf: formulaURL) {
                let formulaDTOs = try decoder.decode([FormulaDTO].self, from: formulaData)
                packages.reserveCapacity(packages.count + formulaDTOs.count)
                for formula in formulaDTOs {
                    packages.append(Package(id: formula.name, token: formula.name, name: formula.name, desc: formula.desc ?? "", homepage: formula.homepage ?? "", version: formula.versions?.stable ?? "", kind: .formula, dependencies: formula.dependencies))
                }
            }
            
            return packages.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value
    }
}

// Internal DTOs for parsing
private struct CaskDTO: Decodable {
    let token: String
    let name: [String]
    let desc: String?
    let homepage: String?
    let version: String?
    let artifacts: [ArtifactDTO]?
    let depends_on: CaskDependsOnDTO?
}

private struct CaskDependsOnDTO: Decodable {
    let formula: [String]?
}

private struct ArtifactDTO: Decodable {
    let app: [String]?
    
    enum CodingKeys: String, CodingKey {
        case app
    }
    
    init(from decoder: Decoder) throws {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        // artifacts can be strings or objects, we only care about the objects with "app" key
        self.app = try? container?.decode([String].self, forKey: .app)
    }
}

private struct FormulaDTO: Decodable {
    let name: String
    let desc: String?
    let homepage: String?
    let versions: FormulaVersionsDTO?
    let dependencies: [String]?
}

private struct FormulaVersionsDTO: Decodable {
    let stable: String?
}
