import Fuse
import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AppState {
    // Core Services
    let brewManager: BrewManager
    let catalogueService: CatalogueService
    let iconService: IconService
    let updater = UpdaterController()
    
    var isBrewInstalled: Bool {
        let path = brewManager.brewPath
        return FileManager.default.fileExists(atPath: path)
    }
    
    var hasFullDiskAccess: Bool {
        // Heuristic: check if we can list a protected directory or check homebrew cache
        let homebrewCache = "/Library/Caches/Homebrew"
        return FileManager.default.isReadableFile(atPath: homebrewCache)
    }
    
    // Catalogue Data
    var catalogue: [Package] = []
    var filteredCatalogue: [Package] = []
    var installedPackages: [Package] = []
    var installedPackageIds: Set<String> = [] // For fast lookups
    var outdatedPackages: [OutdatedPackage] = []
    
    // Console Logs
    var consoleLog: [ConsoleEntry] = []
    
    // Active Operations
    var activeOperations: [String: InstallOperation] = [:]
    
    // Analytics
    var storageUsage: StorageUsage = .empty
    
    var recommendations: [Package] = []
    
    // App State
    var onboardingComplete: Bool = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") {
        didSet {
            UserDefaults.standard.set(onboardingComplete, forKey: "hasCompletedOnboarding")
        }
    }
    
    var isCatalogueLoading: Bool = false
    var isBootstrapping: Bool = false // For whole-app sync
    var isSearching: Bool = false
    var catalogueError: String? = nil
    var selectedTab: AppTab = .home // Global navigation state
    var selectedPackage: Package? // Global selection for detail sheets
    
    // Quick Actions Logic
    func runBrewDoctor() async {
        let op = InstallOperation(id: "Brew Doctor", status: .running)
        activeOperations["brew-doctor"] = op
        
        appendLog(command: "brew doctor", line: "Running system diagnostics...")
        var foundWarnings = false
        for await event in brewManager.run(["doctor"]) {
            if case .line(let line) = event {
                appendLog(command: "brew doctor", line: line)
                activeOperations["brew-doctor"]?.currentStep = line
                if line.contains("Warning:") { foundWarnings = true }
            }
        }
        
        if foundWarnings {
            errorMessage = "Brew Doctor found issues. See console for details and suggested fixes."
        }
        
        activeOperations.removeValue(forKey: "brew-doctor")
    }
    
    func fixSystemPath() async {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let rcFile = shell.contains("zsh") ? "~/.zshrc" : "~/.bash_profile"
        let expandedRC = (rcFile as NSString).expandingTildeInPath
        let rcURL = URL(fileURLWithPath: expandedRC)
        
        let pathLine = "\n# OpenBrew path injection\nexport PATH=\"/opt/homebrew/bin:/opt/homebrew/sbin:$PATH\"\n"
        appendLog(command: "fix-path", line: "Updating shell configuration: \(rcFile)...")
        
        do {
            if FileManager.default.fileExists(atPath: expandedRC) {
                let fileHandle = try FileHandle(forWritingTo: rcURL)
                try fileHandle.seekToEnd()
                if let data = pathLine.data(using: .utf8) {
                    try fileHandle.write(contentsOf: data)
                }
                try fileHandle.close()
            } else {
                try pathLine.write(to: rcURL, atomically: true, encoding: .utf8)
            }
            appendLog(command: "fix-path", line: "Successfully updated \(rcFile). Please restart your terminal/app for changes to take effect.")
        } catch {
            appendLog(command: "fix-path", line: "Failed to update \(rcFile): \(error.localizedDescription)", isError: true)
        }
    }
    
    func runCleanup() async {
        let op = InstallOperation(id: "Cleanup", status: .running)
        activeOperations["brew-cleanup"] = op
        
        appendLog(command: "brew cleanup", line: "Starting cache cleanup...")
        for await event in brewManager.run(["cleanup", "--prune=all"]) {
            if case .line(let line) = event {
                appendLog(command: "brew cleanup", line: line)
                activeOperations["brew-cleanup"]?.currentStep = line
            }
        }
        activeOperations.removeValue(forKey: "brew-cleanup")
    }
    
    private var searchTask: Task<Void, Never>?
    private var lastSearchQuery: String = ""
    
    // Log batching
    private var pendingLogs: [ConsoleEntry] = []
    private var logBatchTask: Task<Void, Never>?
    
    var errorMessage: String?
    
    var brewPath: String {
        get { UserDefaults.standard.string(forKey: "brewPath") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "brewPath") }
    }
    
    init() {
        // Resolve brew path
        let resolvedPath: String
        if let savedPath = UserDefaults.standard.string(forKey: "brewPath"), !savedPath.isEmpty {
            resolvedPath = savedPath
        } else if FileManager.default.fileExists(atPath: "/opt/homebrew/bin/brew") {
            resolvedPath = "/opt/homebrew/bin/brew"
        } else if FileManager.default.fileExists(atPath: "/usr/local/bin/brew") {
            resolvedPath = "/usr/local/bin/brew"
        } else {
            resolvedPath = "/opt/homebrew/bin/brew" // Default
        }
        
        let brew = BrewManager(path: resolvedPath)
        self.brewManager = brew
        self.catalogueService = CatalogueService()
        self.iconService = IconService(brewManager: brew)
        
        brew.setOnLog { [weak self] command, line, isError in
            self?.queueLogEntry(command: command, line: line, isError: isError)
        }
    }
    
    private func queueLogEntry(command: String, line: String, isError: Bool) {
        let entry = ConsoleEntry(command: command, line: line, isError: isError)
        
        // Batch log updates to prevent MainActor congestion
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.pendingLogs.append(entry)
            
            if self.logBatchTask == nil {
                self.logBatchTask = Task {
                    try? await Task.sleep(for: .milliseconds(100))
                    self.flushLogs()
                    self.logBatchTask = nil
                }
            }
        }
    }
    
    @MainActor
    private func flushLogs() {
        guard !pendingLogs.isEmpty else { return }
        consoleLog.append(contentsOf: pendingLogs)
        pendingLogs.removeAll()
        
        if consoleLog.count > 2000 {
            consoleLog.removeFirst(consoleLog.count - 2000)
        }
    }
    
    @MainActor
    func appendLog(command: String, line: String, isError: Bool = false) {
        let entry = ConsoleEntry(command: command, line: line, isError: isError)
        consoleLog.append(entry)
        
        if consoleLog.count > 2000 {
            consoleLog.removeFirst()
        }
    }
    
    @MainActor
    func clearLog() {
        consoleLog.removeAll()
        pendingLogs.removeAll()
    }

    func performSearch(query: String) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedQuery == lastSearchQuery { return }
        lastSearchQuery = trimmedQuery
        
        searchTask?.cancel()
        
        if trimmedQuery.isEmpty {
            filteredCatalogue = catalogue
            isSearching = false
            return
        }
        
        isSearching = true
        
        searchTask = Task.detached(priority: .userInitiated) { [weak self] in
            guard let self = self else { return }
            
            let query = trimmedQuery
            let packages = await self.catalogue
            
            // Use Fuse for fuzzy searching
            let fuse = Fuse()
            let results = packages.filter { pkg in
                fuse.search(query, in: pkg.searchContent) != nil
            }
            
            if Task.isCancelled { return }
            
            await MainActor.run {
                self.filteredCatalogue = results
                self.isSearching = false
            }
        }
    }

    
    @MainActor
    func refreshInstalledPackages() async {
        do {
            let output = try await brewManager.runAndCollect(["info", "--json=v2", "--installed"])
            guard let data = output.data(using: .utf8) else { return }
            
            // Decode on background thread
            let (installed, installedIds) = try await Task.detached(priority: .userInitiated) {
                let result = try JSONDecoder().decode(BrewInfoV2Response.self, from: data)
                
                var installed: [Package] = []
                var installedIds: Set<String> = []
                
                for cask in result.casks {
                    let name = cask.name.first ?? cask.token
                    installed.append(Package(
                        id: cask.token,
                        token: cask.token,
                        name: name,
                        desc: cask.desc ?? "",
                        homepage: cask.homepage ?? "",
                        version: cask.version ?? "",
                        kind: .cask
                    ))
                    installedIds.insert(cask.token)
                }
                
                for formula in result.formulae {
                    installed.append(Package(
                        id: formula.name,
                        token: formula.name,
                        name: formula.name,
                        desc: formula.desc ?? "",
                        homepage: formula.homepage ?? "",
                        version: formula.versions.stable ?? "",
                        kind: .formula
                    ))
                    installedIds.insert(formula.name)
                }
                
                return (installed.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }, installedIds)
            }.value
            
            self.installedPackages = installed
            self.installedPackageIds = installedIds
            
            // Index in Spotlight
            Task { await SpotlightService.shared.indexPackages(installed) }
        } catch {
            print("Failed to refresh installed packages: \(error)")
        }
    }
    
    @MainActor
    func refreshOutdatedPackages() async {
        do {
            let output = try await brewManager.runAndCollect(["outdated", "--json=v2"])
            guard let data = output.data(using: .utf8) else { return }
            
            // Decode on background thread
            let outdated = try await Task.detached(priority: .userInitiated) {
                let result = try JSONDecoder().decode(BrewOutdatedV2Response.self, from: data)
                
                var outdated: [OutdatedPackage] = []
                
                for formula in result.formulae {
                    outdated.append(OutdatedPackage(
                        name: formula.name,
                        installedVersions: formula.installed_versions,
                        currentVersion: formula.current_version,
                        kind: .formula
                    ))
                }
                
                for cask in result.casks {
                    outdated.append(OutdatedPackage(
                        name: cask.name,
                        installedVersions: cask.installed_versions,
                        currentVersion: cask.current_version,
                        kind: .cask
                    ))
                }
                
                return outdated.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            }.value
            
            self.outdatedPackages = outdated
        } catch {
            print("Failed to refresh outdated packages: \(error)")
        }
    }
    
    @MainActor
    func bootstrap() async {
        guard !isBootstrapping else { return }
        LoggerService.shared.log("Starting bootstrap process")
        isBootstrapping = true
        isCatalogueLoading = true
        catalogueError = nil
        
        do {
            // Parallel fetch of all essential data
            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    do {
                        let loaded = try await self.catalogueService.loadCatalogue()
                        await MainActor.run {
                            self.catalogue = loaded
                            self.filteredCatalogue = loaded
                        }
                    } catch {
                        let msg = error.localizedDescription
                        await MainActor.run { self.catalogueError = msg }
                    }
                }
                group.addTask { await self.refreshInstalledPackages() }
                group.addTask { await self.refreshOutdatedPackages() }
                group.addTask { await self.refreshStorageUsage() }
                group.addTask { await self.refreshRecommendations() }
            }
            
            isCatalogueLoading = false
            isBootstrapping = false
        }
    }
    
    @MainActor
    func refreshStorageUsage() async {
        let usage = await brewManager.getStorageUsage()
        self.storageUsage = usage
    }
    
    @MainActor
    func refreshRecommendations() async {
        guard !catalogue.isEmpty else { return }
        
        var suggestedTokens = Set<String>()
        let installedTokens = Set(installedPackages.map { $0.token })
        
        // 1. Rule-based suggestions
        let rules: [String: [String]] = [
            "git": ["gh", "git-delta", "lazygit", "git-lfs"],
            "docker": ["kubernetes-cli", "helm", "colima", "docker-compose"],
            "python": ["poetry", "pyenv", "black", "pipenv"],
            "node": ["nvm", "yarn", "pnpm"],
            "visual-studio-code": ["font-fira-code-nerd-font", "sublime-text", "postman"],
            "go": ["golangci-lint", "delve"],
            "rust": ["rustup-init", "cargo-edit"]
        ]
        
        for (trigger, suggestions) in rules {
            if installedTokens.contains(trigger) {
                suggestedTokens.formUnion(suggestions)
            }
        }
        
        // 2. Essentials (if not installed)
        let essentials = ["iterm2", "rectangle", "stats", "alt-tab", "hiddenbar", "raycast", "monitorcontrol"]
        suggestedTokens.formUnion(essentials)
        
        // Filter out already installed and map to Packages
        let finalTokens = suggestedTokens.subtracting(installedTokens)
        self.recommendations = Array(catalogue.filter { finalTokens.contains($0.token) }
            .shuffled()
            .prefix(10))
    }
    
    // MARK: - Operations
    
    func performOperation(package: Package) async {
        let isInstalled = installedPackageIds.contains(package.id)
        let command = isInstalled ? "uninstall" : "install"
        
        let op = InstallOperation(id: package.token, status: .running)
        activeOperations[package.token] = op
        
        let stream = brewManager.run([command, package.token])
        var hasError = false
        
        for await event in stream {
            switch event {
            case .line(let line):
                appendLog(command: "brew \(command)", line: line)
                activeOperations[package.token]?.currentStep = line
                if line.contains("Error:") || line.contains("[ERROR]") {
                    hasError = true
                    let suggestion = self.getFixSuggestion(for: line)
                    errorMessage = suggestion != nil ? "\(line)\n\n💡 Tip: \(suggestion!)" : line
                }
            case .progress(let step, let pct):
                activeOperations[package.token]?.currentStep = step
                activeOperations[package.token]?.progress = pct
            case .done(_):
                activeOperations.removeValue(forKey: package.token)
                await refreshInstalledPackages()
                await refreshOutdatedPackages()
                await refreshStorageUsage()
                await refreshRecommendations()
                
                NotificationService.shared.notifyOperationComplete(id: "\(command.capitalized): \(package.name)", success: !hasError)
            case .error(let msg):
                appendLog(command: "brew \(command)", line: msg, isError: true)
                activeOperations[package.token]?.status = .failed(msg)
                activeOperations[package.token]?.currentStep = "Failed: \(msg)"
                errorMessage = getFixSuggestion(for: msg) ?? msg
                
                NotificationService.shared.notifyOperationComplete(id: "\(command.capitalized): \(package.name)", success: false)
            }
        }
    }
    
    func performUpgrade(package: Package) async {
        let op = InstallOperation(id: package.token, status: .running)
        activeOperations[package.token] = op
        
        let stream = brewManager.run(["upgrade", package.token])
        var hasError = false
        
        for await event in stream {
            switch event {
            case .line(let line):
                appendLog(command: "brew upgrade", line: line)
                activeOperations[package.token]?.currentStep = line
                if line.contains("Error:") || line.contains("[ERROR]") {
                    hasError = true
                    let suggestion = self.getFixSuggestion(for: line)
                    errorMessage = suggestion != nil ? "\(line)\n\n💡 Tip: \(suggestion!)" : line
                }
            case .progress(let step, let pct):
                activeOperations[package.token]?.currentStep = step
                activeOperations[package.token]?.progress = pct
            case .done(_):
                activeOperations.removeValue(forKey: package.token)
                await refreshInstalledPackages()
                await refreshOutdatedPackages()
                await refreshStorageUsage()
                await refreshRecommendations()
                NotificationService.shared.notifyOperationComplete(id: "Upgrade: \(package.name)", success: !hasError)
            case .error(let msg):
                appendLog(command: "brew upgrade", line: msg, isError: true)
                activeOperations[package.token]?.status = .failed(msg)
                activeOperations[package.token]?.currentStep = "Failed: \(msg)"
                errorMessage = getFixSuggestion(for: msg) ?? msg
                NotificationService.shared.notifyOperationComplete(id: "Upgrade: \(package.name)", success: false)
            }
        }
    }
    
    private func getFixSuggestion(for error: String) -> String? {
        let lower = error.lowercased()
        if lower.contains("permission denied") || lower.contains("noperm") {
            return "Try checking folder access or run 'brew doctor' in terminal."
        } else if lower.contains("network") || lower.contains("connection") || lower.contains("timed out") {
            return "Please check your internet connection and try again."
        } else if lower.contains("no such file") || lower.contains("not found") {
            return "A dependency might be missing. Try 'Update Homebrew' in Settings."
        } else if lower.contains("already installed") {
            return "This package is already installed."
        } else if lower.contains("already locked") || lower.contains("lock file") {
            return "Another Homebrew process is running. Please wait or run 'System Optimization' in Settings."
        } else if lower.contains("could not symlink") || lower.contains("linking") || lower.contains("conflicts") {
            return "This package has linking conflicts. Try running 'Fix PATH' in Quick Actions or 'brew link --overwrite' for this package."
        }

        return nil
    }
}

// MARK: - AppState implementation ends here
