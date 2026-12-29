import SwiftUI

struct UpdatesView: View {
    @Environment(AppState.self) private var appState
    @State private var isRefreshing = false
    @State private var updatingAll = false
    
    var body: some View {
        ZStack {
            AppTheme.crystalBackground().ignoresSafeArea()
            
            // Ambient glow
            RadialGradient(colors: [Color.blue.opacity(0.05), .clear], center: .topLeading, startRadius: 0, endRadius: 600)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                if appState.outdatedPackages.isEmpty && !isRefreshing {
                    VStack(spacing: 24) {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.1))
                                .frame(width: 120, height: 120)
                            
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.green)
                                .shadow(color: .green.opacity(0.3), radius: 10, x: 0, y: 5)
                        }
                        
                        VStack(spacing: 8) {
                            Text("Everything is Fresh")
                                .font(.system(.title2, design: .rounded).bold())
                            Text("All your packages are up to date.")
                                .foregroundStyle(.secondary)
                        }
                        
                        Button {
                            Task { await refreshData() }
                        } label: {
                            Label("Check Again", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            ForEach(appState.outdatedPackages) { package in
                                UpdateRow(package: package)
                                    .padding(.vertical, 4)
                            }
                        } header: {
                            HStack {
                                Text("\(appState.outdatedPackages.count) Updates Available")
                                Spacer()
                                Button {
                                    Task { await updateAll() }
                                } label: {
                                    Label("Update All", systemImage: "arrow.up.circle.fill")
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(Color.accentColor)
                                .font(.system(size: 11, weight: .bold))
                                .disabled(updatingAll || appState.outdatedPackages.isEmpty)
                            }
                            .font(.system(size: 11, weight: .bold))
                            .textCase(.uppercase)
                            .padding(.vertical, 8)
                        }
                    }
                    .listStyle(.inset)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .task {
            await refreshData()
        }
        .refreshable {
            await refreshData()
        }
    }
    
    private func refreshData() async {
        withAnimation { isRefreshing = true }
        await appState.refreshOutdatedPackages()
        withAnimation { isRefreshing = false }
    }
    
    private func updateAll() async {
        withAnimation { updatingAll = true }
        appState.appendLog(command: "brew upgrade", line: "Starting bulk upgrade of all packages...")
        
        let stream = appState.brewManager.run(["upgrade"])
        for await _ in stream { }
        
        await refreshData()
        await appState.refreshInstalledPackages()
        withAnimation { updatingAll = false }
    }
}

private struct UpdateRow: View {
    @Environment(AppState.self) private var appState
    let package: OutdatedPackage
    
    private var operation: InstallOperation? {
        appState.activeOperations[package.name]
    }
    
    private var isUpdating: Bool {
        operation != nil
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 16) {
                PackageIconView(package: Package(
                    id: package.name,
                    token: package.name,
                    name: package.name,
                    desc: "",
                    homepage: "",
                    version: package.currentVersion,
                    kind: package.kind
                ), size: 40)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(package.name)
                        .font(.system(.body, design: .rounded).weight(.semibold))
                    
                    HStack(spacing: 6) {
                        Text(package.installedVersions.first ?? "?")
                        Image(systemName: "arrow.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Text(package.currentVersion)
                            .foregroundStyle(.green)
                            .fontWeight(.medium)
                    }
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Button(isUpdating ? "Updating…" : "Update") {
                    Task {
                        await appState.performUpgrade(package: Package(
                            id: package.name,
                            token: package.name,
                            name: package.name,
                            desc: "",
                            homepage: "",
                            version: package.currentVersion,
                            kind: package.kind
                        ))
                    }
                }
                .buttonStyle(.bordered)
                .tint(.accentColor)
                .controlSize(.regular)
                .disabled(isUpdating)
            }
            
            if let op = operation {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: op.progress)
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                    
                    Text(op.currentStep)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.leading, 56) // Align with text
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(), value: isUpdating)
    }
}
