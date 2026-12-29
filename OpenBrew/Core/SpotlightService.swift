import Foundation
import CoreSpotlight
import UniformTypeIdentifiers

@MainActor
final class SpotlightService {
    static let shared = SpotlightService()
    
    func indexPackages(_ packages: [Package]) async {
        let items = packages.map { package -> CSSearchableItem in
            let attributeSet = CSSearchableItemAttributeSet(contentType: .application)
            attributeSet.title = package.name
            attributeSet.contentDescription = package.desc
            attributeSet.keywords = [package.token, "homebrew", "openbrew", package.kind.rawValue]
            
            // Link to the app's custom URL scheme if we had one, or just the token
            let item = CSSearchableItem(
                uniqueIdentifier: package.token,
                domainIdentifier: "com.ayanshpaliwal.OpenBrew.packages",
                attributeSet: attributeSet
            )
            return item
        }
        
        do {
            try await CSSearchableIndex.default().indexSearchableItems(items)
        } catch {
            print("Failed to index items for Spotlight: \(error)")
        }
    }
    
    func removePackages(_ tokens: [String]) async {
        do {
            try await CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: tokens)
        } catch {
            print("Failed to delete items from Spotlight: \(error)")
        }
    }
}
