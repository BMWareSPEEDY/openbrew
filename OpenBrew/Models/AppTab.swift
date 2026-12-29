import Foundation

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case explore
    case installed
    case updates
    case settings
    
    var id: String { self.rawValue }
    
    var title: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .installed: return "Installed"
        case .updates: return "Updates"
        case .settings: return "Settings"
        }
    }
    
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .explore: return "magnifyingglass"
        case .installed: return "shippingbox.fill"
        case .updates: return "arrow.clockwise.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}
