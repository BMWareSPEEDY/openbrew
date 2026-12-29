import Foundation

/// The core engine responsible for executing Homebrew commands.
///
/// `BrewManager` manages the lifecycle of `Process` instances, handles output streaming,
/// and ensures that only one modification command runs at a time using `BrewThrottler`.
final class BrewManager {
    /// The absolute path to the Homebrew executable.
    let brewPath: String
    private var onLog: ((String, String, Bool) -> Void)?
    
    // Limit concurrent brew processes to 1 as Homebrew uses global locks for modifications
    private let throttler = BrewThrottler(maxConcurrent: 1)
    
    init(path: String) {
        self.brewPath = path
    }
    
    func setOnLog(_ onLog: @escaping (String, String, Bool) -> Void) {
        self.onLog = onLog
    }
    
    /// Checks if the Homebrew binary exists at the configured path.
    func isBrewInstalled() -> Bool {
        return FileManager.default.fileExists(atPath: brewPath)
    }
    
    /// Executes a Homebrew command with the provided arguments.
    /// - Parameter arguments: The array of arguments to pass to the `brew` command.
    /// - Returns: An `AsyncStream` yielding `BrewEvent`s (lines, progress, completion status).
    func run(_ arguments: [String]) -> AsyncStream<BrewEvent> {
        let commandString = "brew " + arguments.joined(separator: " ")
        LoggerService.shared.log("Executing: \(commandString)")
        
        return AsyncStream { continuation in
            let process = Process()
            let outPipe = Pipe()
            let errPipe = Pipe()
            
            continuation.onTermination = { @Sendable _ in
                if process.isRunning {
                    process.terminate()
                }
            }
            
            Task {
                await throttler.wait()
                
                process.executableURL = URL(fileURLWithPath: self.brewPath)
                process.arguments = arguments
                
                var env = ProcessInfo.processInfo.environment
                let brewBin = "/opt/homebrew/bin:/usr/local/bin"
                let brewSbin = "/opt/homebrew/sbin:/usr/local/sbin"
                let currentPath = env["PATH"] ?? ""
                env["PATH"] = "\(brewBin):\(brewSbin):\(currentPath)"
                
                if !arguments.contains("update") && !arguments.contains("upgrade") {
                    env["HOMEBREW_NO_AUTO_UPDATE"] = "1"
                }
                process.environment = env
                
                process.standardOutput = outPipe
                process.standardError = errPipe
                
                let outHandle = outPipe.fileHandleForReading
                let errHandle = errPipe.fileHandleForReading
                
                let lineBuffer = LineBuffer()
                
                outHandle.readabilityHandler = { [weak self] handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    
                    let lines = lineBuffer.append(data: data)
                    for line in lines {
                        self?.log(commandString, line, false)
                        continuation.yield(.line(line))
                        if let progress = BrewManager.parseProgress(line) {
                            continuation.yield(.progress(progress.0, progress.1))
                        }
                    }
                }
                
                errHandle.readabilityHandler = { [weak self] handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    
                    let lines = lineBuffer.append(data: data)
                    for line in lines {
                        self?.log(commandString, "[STDERR] \(line)", true)
                        continuation.yield(.line(line))
                        if let progress = BrewManager.parseProgress(line) {
                            continuation.yield(.progress(progress.0, progress.1))
                        }
                    }
                }
                
                process.terminationHandler = { [weak self, arguments] proc in
                    outHandle.readabilityHandler = nil
                    errHandle.readabilityHandler = nil
                    
                    if let line = lineBuffer.flush(), !line.isEmpty {
                        self?.log(commandString, line, false)
                        continuation.yield(.line(line))
                    }
                    
                    if let error = proc.terminationReason == .uncaughtSignal ? "Interrupted" : nil {
                        LoggerService.shared.error("Process failed: \(error)")
                        continuation.yield(.error(error))
                    } else {
                        LoggerService.shared.log("Process finished with status: \(proc.terminationStatus)")
                        continuation.yield(.done(proc.terminationStatus))
                    }

                    let status = proc.terminationStatus
                    if status != 0 {
                        let isDoctorWarning = arguments.contains("doctor") && status == 1
                        let level = isDoctorWarning ? "[WARNING]" : "[ERROR]"
                        self?.log(commandString, "\(level) brew exited with code \(status)", !isDoctorWarning)
                    }
                    Task { await self?.throttler.signal() }
                    continuation.finish()
                }
                
                do {
                    if !Task.isCancelled {
                        try process.run()
                    } else {
                        await throttler.signal()
                        continuation.finish()
                    }
                } catch {
                    self.log(commandString, "[ERROR] Process failed to start: \(error.localizedDescription)", true)
                    continuation.yield(.error(error.localizedDescription))
                    await throttler.signal()
                    continuation.finish()
                }
            }
        }
    }
    
    nonisolated private func log(_ command: String, _ line: String, _ isError: Bool) {
        DispatchQueue.main.async {
            self.onLog?(command, line, isError)
        }
    }
    
    nonisolated static func parseProgress(_ line: String) -> (String, Double)? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Pattern: ########## 100.0%
        if let range = trimmed.range(of: #"\d+(\.\d+)?%"#, options: .regularExpression) {
            let pctStr = String(trimmed[range]).replacingOccurrences(of: "%", with: "")
            if let pct = Double(pctStr) {
                return ("Downloading...", pct / 100.0)
            }
        }
        
        if trimmed.contains("==> Downloading") {
            return ("Downloading...", 0.1)
        } else if trimmed.contains("==> Pouring") {
            return ("Pouring...", 0.8)
        } else if trimmed.contains("==> Installing") {
            return ("Installing...", 0.9)
        } else if trimmed.contains("==> Verifying") {
            return ("Verifying...", 0.95)
        }
        
        return nil
    }
    
    func runAndCollect(_ arguments: [String]) async throws -> String {
        return try await runGenericCommand(executable: self.brewPath, arguments: arguments, useThrottler: true)
    }
    
    /// Executes a system command and returns the output.
    /// Centralizes Process calls to comply with architectural rules.
    func runGenericCommand(executable: String, arguments: [String], useThrottler: Bool = false) async throws -> String {
        let commandString = "\(executable) \(arguments.joined(separator: " "))"
        LoggerService.shared.log("Executing System Command: \(commandString)")
        
        if useThrottler {
            await throttler.wait()
        }
        
        defer {
            if useThrottler {
                Task { await signalThrottler() }
            }
        }
        
        return try await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            
            let outPipe = Pipe()
            process.standardOutput = outPipe
            process.standardError = nil
            
            try process.run()
            
            let data = try outPipe.fileHandleForReading.readToEnd()
            process.waitUntilExit()
            
            if let data = data, let str = String(data: data, encoding: .utf8) {
                return str
            }
            return ""
        }.value
    }

    private func signalThrottler() async {
        await throttler.signal()
    }
    
    func getStorageUsage() async -> StorageUsage {
        let prefix: String
        if brewPath.contains("/opt/homebrew") {
            prefix = "/opt/homebrew"
        } else {
            prefix = "/usr/local"
        }
        
        let cellar = "\(prefix)/Cellar"
        let caskroom = "\(prefix)/Caskroom"
        let cache = (NSHomeDirectory() as NSString).appendingPathComponent("Library/Caches/Homebrew")
        
        async let formulae = getDirectorySize(at: cellar)
        async let casks = getDirectorySize(at: caskroom)
        async let caches = getDirectorySize(at: cache)
        
        return await StorageUsage(
            formulaeSize: formulae,
            casksSize: casks,
            cacheSize: caches
        )
    }
    
    private func getDirectorySize(at path: String) async -> Int64 {
        do {
            let output = try await runGenericCommand(executable: "/usr/bin/du", arguments: ["-sk", path])
            // du -sk output: "123456\t/path/to/dir"
            let sizeStr = output.components(separatedBy: .whitespaces).first ?? "0"
            return (Int64(sizeStr) ?? 0) * 1024 // Convert KB to Bytes
        } catch {
            LoggerService.shared.error("Failed to get directory size: \(error.localizedDescription)")
            return 0
        }
    }
}

enum BrewEvent: Sendable {
    case line(String)
    case progress(String, Double)
    case done(Int32)
    case error(String)
}

/// A thread-safe buffer for splitting raw data into lines, handling both \n and \r.
private final class LineBuffer: @unchecked Sendable {
    nonisolated(unsafe) private var buffer = Data()
    private let lock = NSLock()
    
    nonisolated func append(data: Data) -> [String] {
        lock.lock()
        defer { lock.unlock() }
        
        buffer.append(data)
        var lines: [String] = []
        
        // Find either \n (0x0A) or \r (0x0D)
        while true {
            let nextLF = buffer.firstIndex(of: 0x0a)
            let nextCR = buffer.firstIndex(of: 0x0d)
            
            let splitIndex: Int?
            if let lf = nextLF, let cr = nextCR {
                splitIndex = min(lf, cr)
            } else {
                splitIndex = nextLF ?? nextCR
            }
            
            guard let index = splitIndex else { break }
            
            let lineData = buffer.subdata(in: 0..<index)
            buffer.removeSubrange(0..<(index + 1))
            
            if let line = String(data: lineData, encoding: .utf8)?.trimmingCharacters(in: .newlines), !line.isEmpty {
                lines.append(line)
            }
        }
        return lines
    }
    
    nonisolated func flush() -> String? {
        lock.lock()
        defer { lock.unlock() }
        let line = String(data: buffer, encoding: .utf8)?.trimmingCharacters(in: .newlines)
        buffer.removeAll()
        return line
    }
}

/// A non-blocking throttler for Homebrew processes to avoid priority inversion.
actor BrewThrottler {
    private let maxConcurrent: Int
    private var runningCount = 0
    private var pending: [CheckedContinuation<Void, Never>] = []
    
    init(maxConcurrent: Int) {
        self.maxConcurrent = maxConcurrent
    }
    
    func wait() async {
        if runningCount < maxConcurrent {
            runningCount += 1
            return
        }
        
        await withCheckedContinuation { continuation in
            pending.append(continuation)
        }
    }
    
    func signal() {
        if !pending.isEmpty {
            let next = pending.removeFirst()
            next.resume()
        } else {
            runningCount -= 1
        }
    }
}
