import Foundation

struct ConsoleEntry: Identifiable {
    let id: UUID
    let timestamp: Date
    let command: String      // The brew command that produced this line
    let line: String         // The raw output line
    let isError: Bool        // Whether this line came from stderr
    
    init(id: UUID = UUID(), timestamp: Date = Date(), command: String, line: String, isError: Bool = false) {
        self.id = id
        self.timestamp = timestamp
        self.command = command
        self.line = line
        self.isError = isError
    }
}
