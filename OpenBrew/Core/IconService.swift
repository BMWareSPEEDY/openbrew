import AppKit
import Foundation
import Kingfisher

actor IconService {
    private let brewManager: BrewManager
    private let appCasksBaseURL = "https://raw.githubusercontent.com/App-Fair/appcasks/master/Casks/"
    
    init(brewManager: BrewManager) {
        self.brewManager = brewManager
        // Configure Kingfisher for macOS
        ImageCache.default.diskStorage.config.sizeLimit = 250 * 1024 * 1024 // 250MB
    }
    
    func clearCache() {
        ImageCache.default.clearMemoryCache()
        ImageCache.default.clearDiskCache()
    }
    
    func iconURL(for package: Package) -> URL? {
        if package.kind == .cask {
            return URL(string: "\(appCasksBaseURL)\(package.token).png")
        }
        
        // For Formulae, we still use the favicon/logo provider waterfall if needed,
        // but often we just return nil and let the view handle the fallback symbol.
        return nil
    }
    
    func icon(for package: Package) async -> NSImage? {
        // This is now primarily used for local extraction or symbols
        if package.kind == .cask {
            if let localIcon = await extractInstalledCaskIcon(token: package.token) {
                return localIcon
            }
        }
        
        return generateFormulaIcon(for: package)
    }
    
    private func extractInstalledCaskIcon(token: String) async -> NSImage? {
        let appDirs = ["/Applications", "/System/Applications", "~/Applications"]
        let fileManager = FileManager.default
        let normalizedToken = token.replacingOccurrences(of: "-", with: "").lowercased()
        
        for dir in appDirs {
            let expandedDir = (dir as NSString).expandingTildeInPath
            let url = URL(fileURLWithPath: expandedDir)
            
            guard let enumerator = fileManager.enumerator(at: url,
                                                        includingPropertiesForKeys: [.isDirectoryKey],
                                                        options: [.skipsSubdirectoryDescendants, .skipsHiddenFiles]) else { continue }
            
            let contents = enumerator.allObjects as? [URL] ?? []
            for fileURL in contents {
                let fileName = fileURL.lastPathComponent.lowercased()
                if fileName.contains(normalizedToken) || fileName.contains(token.lowercased()) {
                    return NSWorkspace.shared.icon(forFile: fileURL.path)
                }
            }
        }
        return nil
    }

    
    private func saveAndReturnIcon(from path: String, to cacheURL: URL, for token: String) -> NSImage? {
        let icon = NSWorkspace.shared.icon(forFile: path)
        if let tiff = icon.tiffRepresentation, 
           let rep = NSBitmapImageRep(data: tiff), 
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: cacheURL)
        }
        IconCache.shared.setImage(icon, for: token)
        return icon
    }
    
    private func findWithSpotlight(_ appName: String) async -> String? {
        // Sanitize single quotes to prevent query injection
        let sanitizedName = appName.replacingOccurrences(of: "'", with: "\\'")
        let query = "kMDItemContentType == 'com.apple.application-bundle' && kMDItemFSName == '\(sanitizedName).app'"
        
        do {
            let output = try await brewManager.runGenericCommand(executable: "/usr/bin/mdfind", arguments: [query])
            if let firstLine = output.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: .newlines).first, !firstLine.isEmpty {
                return firstLine
            }
        } catch {
            LoggerService.shared.error("mdfind failed: \(error.localizedDescription)")
            return nil
        }
        return nil
    }
    
    private func generateFormulaIcon(for package: Package) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 24, weight: .semibold)
        let symbolName: String
        
        let desc = package.desc.lowercased()
        if desc.contains("python") || desc.contains("ruby") || desc.contains("node") || desc.contains("compiler") {
            symbolName = "cpu"
        } else if desc.contains("network") || desc.contains("http") || desc.contains("download") {
            symbolName = "network"
        } else if desc.contains("database") || desc.contains("sql") {
            symbolName = "externaldrive.fill"
        } else if desc.contains("security") || desc.contains("encrypt") {
            symbolName = "lock.shield.fill"
        } else {
            symbolName = "terminal.fill"
        }
        
        return NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(config) ?? NSImage()
    }
    
    private func resolveAppNames(for package: Package) async -> [String] {
        // If we already have appNames from the catalogue, use them!
        if let appNames = package.appNames {
            return appNames
        }
        
        if let cached = IconCache.shared.appName(for: package.token) {
            return [cached]
        }
        
        // This fallback should rarely be hit now that CatalogueService parses artifacts
        do {
            let jsonString = try await brewManager.runAndCollect(["info", "--json=v2", package.token])
            if let data = jsonString.data(using: .utf8) {
                let decoder = JSONDecoder()
                let info = try decoder.decode(IconBrewInfo.self, from: data)
                if let cask = info.casks?.first {
                    var names: [String] = []
                    for artifact in cask.artifacts {
                        if let apps = artifact.app {
                            names.append(contentsOf: apps.map { $0.replacingOccurrences(of: ".app", with: "") })
                        }
                    }
                    if let firstName = names.first {
                        IconCache.shared.setAppName(firstName, for: package.token)
                    }
                    return names
                }
            }
        } catch {
            return [package.name]
        }
        
        return [package.name]
    }
}

private struct IconBrewInfo: Decodable, Sendable {
    let casks: [IconCaskInfo]?
    nonisolated init(from decoder: Decoder) throws {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        self.casks = try? container?.decode([IconCaskInfo].self, forKey: .casks)
    }
    enum CodingKeys: String, CodingKey { case casks }
}

private struct IconCaskInfo: Decodable, Sendable {
    let artifacts: [IconArtifact]
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.artifacts = try container.decode([IconArtifact].self, forKey: .artifacts)
    }
    enum CodingKeys: String, CodingKey { case artifacts }
}

private struct IconArtifact: Decodable, Sendable {
    let app: [String]?
    
    enum CodingKeys: String, CodingKey {
        case app
    }
    
    nonisolated init(from decoder: Decoder) throws {
        let container = try? decoder.container(keyedBy: CodingKeys.self)
        self.app = try? container?.decode([String].self, forKey: .app)
    }
}
