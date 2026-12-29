import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    
    @AppStorage("consoleOpen") private var consoleOpen: Bool = false
    @AppStorage("consoleHeight") private var consoleHeight: Double = 220
    
    var body: some View {
        NavigationSplitView {
            List(selection: Bindable(appState).selectedTab) {
                ForEach(AppTab.allCases) { tab in
                    NavigationLink(value: tab) {
                        Label(tab.title, systemImage: tab.icon)
                    }
                    .tag(tab)
                }
            }
            .navigationTitle("OpenBrew")
            .listStyle(.sidebar)
            .badge(appState.outdatedPackages.count)
        } detail: {
            VStack(spacing: 0) {
                ActiveOperationsBar()
                    .animation(.spring(), value: appState.activeOperations.isEmpty)
                
                ZStack {
                    switch appState.selectedTab {
                    case .home: HomeView()
                    case .explore: ExploreView()
                    case .installed: InstalledView()
                    case .updates: UpdatesView()
                    case .settings: SettingsView()
                    }
                }
                .id(appState.selectedTab)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(VisualEffectView(material: .contentBackground, blendingMode: .behindWindow))
                
                if consoleOpen {
                    ConsoleDrawer(isPresented: $consoleOpen, height: Binding(
                        get: { CGFloat(consoleHeight) },
                        set: { consoleHeight = Double($0) }
                    ))
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .sheet(item: Bindable(appState).selectedPackage) { package in
            PackageDetailView(package: package)
        }
        .sheet(isPresented: Binding(
            get: { !appState.onboardingComplete },
            set: { if !$0 { appState.onboardingComplete = true } }
        )) {
            OnboardingView()
        }
        .alert("Homebrew Error", isPresented: Binding(
            get: { appState.errorMessage != nil },
            set: { if !$0 { appState.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            if let msg = appState.errorMessage {
                Text(msg)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { consoleOpen.toggle() }) {
                    Label("Toggle Console", systemImage: "terminal")
                }
                .help("Toggle Console (⌘⌥C)")
                .keyboardShortcut("c", modifiers: [.command, .option])
            }
            
            ToolbarItem(placement: .primaryAction) {
                Button(action: { 
                    Task { 
                        await appState.bootstrap()
                        await appState.refreshInstalledPackages()
                        await appState.refreshOutdatedPackages()
                    }
                }) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .help("Refresh All Data (⌘R)")
                .keyboardShortcut("r", modifiers: [.command])
            }
        }
        .task {
            await appState.bootstrap()
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
