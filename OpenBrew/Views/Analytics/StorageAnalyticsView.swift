import SwiftUI

struct StorageAnalyticsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            AppTheme.crystalBackground().ignoresSafeArea()
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.secondary)
                    .padding(24)
            }
            .buttonStyle(.plain)
            .zIndex(1)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(AppStrings.storageTitle)
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(AppTheme.primaryGradient)
                        Text(AppStrings.storageSubtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Main Chart & Stats
                    HStack(spacing: 32) {
                        // Donut Chart Placeholder (Simple Circle with Segments)
                        ZStack {
                            StorageDonutChart(usage: appState.storageUsage)
                                .frame(width: 200, height: 200)
                            
                            VStack(spacing: 0) {
                                Text(formatBytes(appState.storageUsage.totalSize))
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                Text(AppStrings.storageTotal)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        // Breakdown List
                        VStack(alignment: .leading, spacing: 16) {
                            StorageStatRow(title: AppStrings.storageFormulae, size: appState.storageUsage.formulaeSize, color: .blue, icon: "terminal.fill")
                            StorageStatRow(title: AppStrings.storageCasks, size: appState.storageUsage.casksSize, color: .red, icon: "desktopcomputer")
                            StorageStatRow(title: AppStrings.storageCache, size: appState.storageUsage.cacheSize, color: .orange, icon: "trash.fill")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(32)
                    .appSurface()
                    
                    // Recommendations
                    VStack(alignment: .leading, spacing: 16) {
                        Text(AppStrings.storageTips)
                            .font(.headline)
                        
                        VStack(spacing: 12) {
                            OptimizationTipRow(
                                title: AppStrings.storageClearCache,
                                subtitle: "You have \(formatBytes(appState.storageUsage.cacheSize)) of temporary downloads.",
                                icon: "trash.circle.fill",
                                buttonTitle: "Clear",
                                action: {
                                    Task {
                                        appState.appendLog(command: "brew cleanup", line: "Clearing caches...")
                                        for await _ in appState.brewManager.run(["cleanup", "-s"]) { }
                                        await appState.refreshStorageUsage()
                                    }
                                }
                            )
                            
                            OptimizationTipRow(
                                title: AppStrings.storagePruneVersions,
                                subtitle: "Remove outdated versions of installed packages.",
                                icon: "arrow.3.trianglepath",
                                buttonTitle: "Prune",
                                action: {
                                    Task {
                                        appState.appendLog(command: "brew cleanup", line: "Pruning old versions...")
                                        for await _ in appState.brewManager.run(["cleanup"]) { }
                                        await appState.refreshStorageUsage()
                                    }
                                }
                            )
                        }
                    }
                }
                .padding(40)
            }
        }
    }
    
    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

private struct StorageDonutChart: View {
    let usage: StorageUsage
    
    var body: some View {
        let total = Double(max(usage.totalSize, 1))
        let formulaePct = Double(usage.formulaeSize) / total
        let casksPct = Double(usage.casksSize) / total
        let cachePct = Double(usage.cacheSize) / total
        
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.1), lineWidth: 20)
            
            // Formulae segment
            Circle()
                .trim(from: 0, to: formulaePct)
                .stroke(Color.blue, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            // Casks segment
            Circle()
                .trim(from: formulaePct, to: formulaePct + casksPct)
                .stroke(Color.red, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            // Cache segment
            Circle()
                .trim(from: formulaePct + casksPct, to: formulaePct + casksPct + cachePct)
                .stroke(Color.orange, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

private struct StorageStatRow: View {
    let title: String
    let size: Int64
    let color: Color
    let icon: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            
            Text(title)
                .font(.body.weight(.medium))
            
            Spacer()
            
            Text(formatBytes(size))
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)
            
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 4, height: 16)
        }
    }
    
    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useGB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

private struct OptimizationTipRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let buttonTitle: String
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppTheme.primaryGradient)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button(buttonTitle, action: action)
                .buttonStyle(.bordered)
        }
        .padding()
        .appSurface()
    }
}
