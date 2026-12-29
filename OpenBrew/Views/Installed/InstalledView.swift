import SwiftUI

struct InstalledView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @State private var selectedPackage: Package?
    @State private var isRefreshing = false
    @State private var packageToDelete: Package?
    
    var filteredPackages: [Package] {
        if searchText.isEmpty {
            return appState.installedPackages
        }
        let lowerQuery = searchText.lowercased()
        return appState.installedPackages.filter { 
            $0.name.lowercased().contains(lowerQuery) || 
            $0.token.lowercased().contains(lowerQuery)
        }
    }
    
    var body: some View {
        List {
            Section {
                ForEach(filteredPackages) { package in
                    PackageRowView(package: package)
        .onTapGesture {
            appState.selectedPackage = package
        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                packageToDelete = package
                            } label: {
                                Label("Uninstall", systemImage: "trash")
                            }
                        }
                }
            } header: {
                HStack {
                    Text("\(filteredPackages.count) installed packages")
                    if isRefreshing {
                        ProgressView()
                            .controlSize(.small)
                            .padding(.leading, 8)
                    }
                }
                .font(.system(size: 11, weight: .bold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .padding(.vertical, 8)
            }
        }
        .listStyle(.inset)
        .searchable(text: $searchText, prompt: "Search installed packages")
        .task {
            await refreshData()
        }
        .refreshable {
            await refreshData()
        }
        .confirmationDialog(
            "Are you sure you want to uninstall \(packageToDelete?.name ?? "")?",
            isPresented: Binding(
                get: { packageToDelete != nil },
                set: { if !$0 { packageToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Uninstall \(packageToDelete?.name ?? "")", role: .destructive) {
                if let package = packageToDelete {
                    Task { await uninstall(package) }
                }
            }
        }
    }
    
    private func refreshData() async {
        isRefreshing = true
        await appState.refreshInstalledPackages()
        isRefreshing = false
    }
    
    private func uninstall(_ package: Package) async {
        appState.activeOperations[package.token] = InstallOperation(id: package.token, status: .running, task: nil)
        
        let output = try? await appState.brewManager.runAndCollect(["uninstall", package.token])
        let success = !(output?.contains("[ERROR]") ?? false)
        
        if success {
            appState.installedPackageIds.remove(package.id)
            await appState.refreshInstalledPackages()
        } else {
            appState.activeOperations[package.token]?.status = .failed("Uninstall failed")
        }
        
        appState.activeOperations.removeValue(forKey: package.token)
    }
}
