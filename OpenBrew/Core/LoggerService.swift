import Foundation

final class LoggerService: Sendable {
    static let shared = LoggerService()
    
    private let logURL: URL
    private let formatter: DateFormatter
    private let lock = NSLock()
    
    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = appSupport.appendingPathComponent("OpenBrew/Logs", isDirectory: true)
        
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        logURL = directory.appendingPathComponent("session.log")
        
        formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        
        // Start fresh for each session for now
        try? "".write(to: logURL, atomically: true, encoding: .utf8)
    }
    
    nonisolated func log(_ message: String, level: String = "INFO", file: String = #file, function: String = #function, line: Int = #line) {
        lock.lock()
        defer { lock.unlock() }
        
        let timestamp = formatter.string(from: Date())
        let fileName = (file as NSString).lastPathComponent
        let logEntry = "[\(timestamp)] [\(level)] [\(fileName):\(line)] \(function) -> \(message)\n"
        
        if let data = logEntry.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logURL.path) {
                if let fileHandle = try? FileHandle(forWritingTo: logURL) {
                    fileHandle.seekToEndOfFile()
                    fileHandle.write(data)
                    fileHandle.closeFile()
                }
            } else {
                try? data.write(to: logURL)
            }
        }
        
        #if DEBUG
        print(logEntry, terminator: "")
        #endif
    }
    
    nonisolated func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: "ERROR", file: file, function: function, line: line)
    }
    
    func getLogURL() -> URL {
        return logURL
    }
}
