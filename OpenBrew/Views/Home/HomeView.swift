import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    @State private var hoveredSection: String?
    @State private var showStorageAnalytics = false
    
    var body: some View {
        ZStack {
            // Premium Depth Background
            AppTheme.crystalBackground()
                .ignoresSafeArea()
            
            // Dynamic Nebula Effect
            RadialGradient(
                stops: [
                    .init(color: Color.blue.opacity(0.1), location: 0),
                    .init(color: .red.opacity(0.05), location: 0.5),
                    .init(color: .clear, location: 1)
                ],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 1000
            )
            .ignoresSafeArea()
            
            RadialGradient(
                stops: [
                    .init(color: Color.red.opacity(0.1), location: 0),
                    .init(color: .clear, location: 0.6)
                ],
                center: .bottomLeading,
                startRadius: 0,
                endRadius: 800
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // Header / Hero
                    VStack(alignment: .leading, spacing: 12) {
                        Text(AppStrings.homeTitle)
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundStyle(AppTheme.primaryGradient)
                        
                        Text(AppStrings.homeSubtitleHealthy)
                            .font(.title2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 40)
                
                    // Status Grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                        StatusCard(title: AppStrings.homeStatusInstalled, value: "\(appState.installedPackages.count)", icon: "shippingbox.fill", color: AppTheme.accentBlue)
                            .accessibilityLabel(AppStrings.homeStatusInstalled + " \(appState.installedPackages.count)")
                        StatusCard(title: AppStrings.homeStatusUpdates, value: "\(appState.outdatedPackages.count)", icon: "arrow.clockwise.circle.fill", color: .orange)
                            .accessibilityLabel(AppStrings.homeStatusUpdates + " \(appState.outdatedPackages.count)")
                        StatusCard(title: AppStrings.homeStatusCasks, value: "\(appState.installedPackages.filter { $0.kind == .cask }.count)", icon: "desktopcomputer", color: AppTheme.accentRed)
                            .accessibilityLabel(AppStrings.homeStatusCasks + " \(appState.installedPackages.filter { $0.kind == .cask }.count)")
                    }
                    
                    HStack(alignment: .top, spacing: 32) {
                        // Left Column: Updates & Suggestions
                        VStack(alignment: .leading, spacing: 24) {
                            SectionHeader(title: AppStrings.homeHeaderUpdates, icon: "sparkles")
                            
                            if appState.outdatedPackages.isEmpty {
                                EmptyStateView(text: AppStrings.homeUpToDate)
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(appState.outdatedPackages.prefix(3)) { outdated in
                                        if let pkg = appState.catalogue.first(where: { $0.token == outdated.name }) {
                                            PackageRowMinimal(package: pkg)
                                        }
                                    }
                                    
                                    if appState.outdatedPackages.count > 3 {
                                        Button(AppStrings.homeViewAll) {
                                            appState.selectedTab = .updates
                                        }
                                        .buttonStyle(.link)
                                        .padding(.top, 4)
                                    }
                                }
                            }
                            
                            SectionHeader(title: AppStrings.homeHeaderRecommended, icon: "hand.thumbsup.fill")
                            VStack(spacing: 12) {
                                RecommendationCard(name: "VS Code", token: "visual-studio-code", desc: "Code editing. Redefined.") {
                                    openPackage("visual-studio-code")
                                }
                                RecommendationCard(name: "ITerm2", token: "iterm2", desc: "Modern terminal replacement.") {
                                    openPackage("iterm2")
                                }
                                RecommendationCard(name: "Raycast", token: "raycast", desc: "Next level productivity tool.") {
                                    openPackage("raycast")
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                        // Right Column: Shortcuts & Quick Actions
                        VStack(alignment: .leading, spacing: 24) {
                            SectionHeader(title: AppStrings.homeHeaderQuickActions, icon: "bolt.fill")
                            
                            VStack(spacing: 12) {
                                ActionTile(title: AppStrings.actionBrewDoctor, icon: "stethoscope", desc: AppStrings.homeActionDoctorDesc, isLoading: appState.activeOperations["brew-doctor"] != nil) {
                                    Task { await appState.runBrewDoctor() }
                                }
                                .accessibilityLabel(AppStrings.actionBrewDoctor)
                                
                                ActionTile(title: AppStrings.actionCleanup, icon: "paintbrush.fill", desc: AppStrings.homeActionCleanupDesc, isLoading: appState.activeOperations["brew-cleanup"] != nil) {
                                    Task { await appState.runCleanup() }
                                }
                                .accessibilityLabel(AppStrings.actionCleanup)
                                
                                ActionTile(title: AppStrings.actionFixPath, icon: "wrench.and.screwdriver.fill", desc: AppStrings.homeActionFixPathDesc, isLoading: false) {
                                    Task { await appState.fixSystemPath() }
                                }
                                .accessibilityLabel(AppStrings.actionFixPath)
                                
                                ActionTile(title: AppStrings.actionStorage, icon: "chart.pie.fill", desc: AppStrings.homeActionStorageDesc, isLoading: false) {
                                    showStorageAnalytics = true
                                }
                                .accessibilityLabel(AppStrings.actionStorage)
                                
                                ActionTile(title: AppStrings.actionRefreshAll, icon: "arrow.clockwise", desc: AppStrings.homeActionRefreshDesc, isLoading: appState.isBootstrapping) {
                                    Task { await appState.bootstrap() }
                                }
                                .accessibilityLabel(AppStrings.actionRefreshAll)
                            }
                        }
                        .frame(width: 260)
                    }
                }
                .padding(40)
            }
            .blur(radius: appState.isBootstrapping ? 12 : 0)
            .animation(.spring(), value: appState.isBootstrapping)
            .sheet(isPresented: $showStorageAnalytics) {
                StorageAnalyticsView()
                    .frame(minWidth: 700, minHeight: 500)
            }
            
            if appState.isBootstrapping {
                VStack(spacing: 24) {
                    ProgressView()
                        .controlSize(.large)
                    
                    VStack(spacing: 4) {
                        Text("Refreshing Hub")
                            .font(.system(.headline, design: .rounded))
                        Text("Syncing catalogue and package status...")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: .black.opacity(0.2), radius: 20)
                }
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .onAppear {
            if appState.catalogue.isEmpty {
                Task { await appState.bootstrap() }
            }
        }
    }
    private func openPackage(_ token: String) {
        if let pkg = appState.catalogue.first(where: { $0.token == token }) {
            appState.selectedPackage = pkg
        }
    }
}

private struct SectionHeader: View {
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.primaryGradient)
            Text(title)
                .font(.headline)
        }
    }
}

private struct StatusCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .appSurface()
    }
}

private struct ActionTile: View {
    let title: String
    let icon: String
    let desc: String
    let isLoading: Bool
    let action: () -> Void
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    if isLoading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: icon)
                            .font(.title3)
                    }
                }
                .frame(width: 32, height: 32)
                .background(AppTheme.primaryGradient.opacity(0.1))
                .clipShape(Circle())
                .foregroundStyle(AppTheme.primaryGradient)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .appSurface()
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .animation(.spring(), value: isHovered)
            .opacity(isLoading ? 0.7 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .onHover { isHovered = $0 }
    }
}

private struct RecommendationCard: View {
    @Environment(AppState.self) private var appState
    let name: String
    let token: String
    let desc: String
    let action: () -> Void
    
    // We need a dummy package object for the icon view if we only have the token
    private var package: Package {
        appState.catalogue.first(where: { $0.token == token }) ?? 
        Package(id: token, token: token, name: name, desc: desc, homepage: "", version: "", kind: .cask)
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                PackageIconView(package: package, size: 32)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.body.weight(.medium))
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .appSurface()
        }
        .buttonStyle(.plain)
    }
}

private struct PackageRowMinimal: View {
    @Environment(AppState.self) private var appState
    let package: Package
    
    var body: some View {
        Button {
            appState.selectedPackage = package
        } label: {
            HStack {
                PackageIconView(package: package, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(package.name)
                        .font(.body.weight(.medium))
                    Text(package.version)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                BadgeView(text: "Update", color: .orange)
            }
            .padding(12)
            .appSurface()
        }
        .buttonStyle(.plain)
    }
}

private struct EmptyStateView: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 40)
            .appSurface()
    }
}
