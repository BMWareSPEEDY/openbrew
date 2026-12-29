import Foundation

struct StorageUsage: Sendable {
    let formulaeSize: Int64 // Bytes
    let casksSize: Int64    // Bytes
    let cacheSize: Int64    // Bytes
    
    var totalSize: Int64 {
        formulaeSize + casksSize + cacheSize
    }
    
    static let empty = StorageUsage(formulaeSize: 0, casksSize: 0, cacheSize: 0)
}
