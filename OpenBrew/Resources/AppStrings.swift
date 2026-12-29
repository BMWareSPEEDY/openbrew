import Foundation

struct AppStrings {
    // Tabs
    static let tabHome = "Home"
    static let tabExplore = "Explore"
    static let tabInstalled = "Installed"
    static let tabSettings = "Settings"

    // Actions
    static let actionRefreshAll = "Refresh All"
    static let actionBrewDoctor = "Brew Doctor"
    static let actionStorage = "Storage"
    static let actionCleanup = "Cleanup"
    static let actionFixPath = "Fix PATH"

    // Operations
    static let opInstall = "Install"
    static let opUninstall = "Uninstall"
    static let opUpdate = "Update"
    static let opUpgrade = "Upgrade"

    // Home View
    static let homeTitle = "OpenBrew Hub"
    static let homeSubtitleHealthy = "Your system is looking healthy."
    static let homeStatusInstalled = "Installed"
    static let homeStatusUpdates = "Updates"
    static let homeStatusCasks = "Casks"
    static let homeHeaderUpdates = "Available Updates"
    static let homeHeaderRecommended = "Recommended Casks"
    static let homeHeaderQuickActions = "Quick Actions"
    static let homeUpToDate = "Everything is up to date!"
    static let homeViewAll = "View All"
    
    static let homeActionDoctorDesc = "Check system health"
    static let homeActionCleanupDesc = "Free up disk space"
    static let homeActionFixPathDesc = "Fix shell environment"
    static let homeActionStorageDesc = "Analyze disk usage"
    static let homeActionRefreshDesc = "Sync latest data"

    // Shared
    static let sharedRetry = "Retry"
    static let sharedLoading = "Loading..."
    static let sharedError = "Error"
    static let sharedDone = "Done"

    // Explore View
    static let exploreSearchPlaceholder = "Search packages..."
    static let exploreSmartSuggestions = "Smart Suggestions"
    static let exploreAllPackages = "All Packages"
    static let exploreSearchResults = "Search Results"
    static func exploreNoResults(_ query: String) -> String {
        return "No packages match \"\(query)\""
    }

    // Storage Analytics
    static let storageTitle = "Storage Analytics"
    static let storageSubtitle = "Analyze and optimize your disk footprint"
    static let storageFormulae = "Formulae"
    static let storageCasks = "Casks"
    static let storageCache = "Cache"
    static let storageTotal = "Total"
    static let storageTips = "Optimization Tips"
    static let storageClearCache = "Clear Build Cache"
    static let storagePruneVersions = "Prune Old Versions"

    // Onboarding
    static let onboardWelcomeTitle = "Welcome to OpenBrew"
    static let onboardWelcomeSubtitle = "The most powerful, native macOS interface for Homebrew."
    static let onboardWhyHomebrewTitle = "Why Homebrew?"
    static let onboardWhyHomebrewDesc = "Homebrew is the essential package manager for macOS, allowing you to install tools like Git, Node.js, and even apps like Discord or VS Code from your command line."
    static let onboardPathTitle = "Homebrew Core"
    static let onboardPathSubtitle = "We need to locate your Homebrew installation to manage your packages."
    static let onboardCheckTitle = "System Health Check"
    static let onboardCheckDesc = "Ensuring your environment is ready for a premium experience."
    static let onboardCompleteTitle = "Ready to Brew!"
    static let onboardCompleteSubtitle = "Your system is configured and ready to go."
    static let onboardStartButton = "Start Brewing"
    static let onboardDetecting = "Detecting..."
    static let onboardNotFound = "Homebrew not found. Please install it from brew.sh first."
}
