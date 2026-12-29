import AppKit
import Foundation

/// A high-performance, thread-safe memory cache for icons to prevent CPU spikes during scrolling.
final class IconCache: @unchecked Sendable {
    nonisolated static let shared = IconCache()
    nonisolated(unsafe) private let cache = NSCache<NSString, NSImage>()
    nonisolated(unsafe) private let appNameCache = NSCache<NSString, NSString>()
    
    init() {
        cache.countLimit = 500 // Max 500 icons in memory
        cache.totalCostLimit = 50 * 1024 * 1024 // ~50MB limit
        appNameCache.countLimit = 1000
    }
    
    nonisolated func image(for token: String) -> NSImage? {
        return cache.object(forKey: token as NSString)
    }
    
    nonisolated func setImage(_ image: NSImage, for token: String) {
        // Estimate cost (width * height * 4 bytes per pixel)
        let cost = Int(image.size.width * image.size.height * 4)
        cache.setObject(image, forKey: token as NSString, cost: cost)
    }
    
    nonisolated func appName(for token: String) -> String? {
        return appNameCache.object(forKey: token as NSString) as String?
    }
    
    nonisolated func setAppName(_ name: String, for token: String) {
        appNameCache.setObject(name as NSString, forKey: token as NSString)
    }
    
    nonisolated func clear() {
        cache.removeAllObjects()
        appNameCache.removeAllObjects()
    }
}
