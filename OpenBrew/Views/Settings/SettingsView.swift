import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var isRunningDoctor = false
    @State private var doctorOutput = ""
    @State private var doctorStatus: HealthStatus = .unknown
    
    enum HealthStatus {
        case unknown, healthy, warning, error
    }
    
    var body: some View {
        ZStack {
            AppTheme.crystalBackground().ignoresSafeArea()
            
            // Subtle ambient glow
            RadialGradient(colors: [Color.blue.opacity(0.05), .clear], center: .topLeading, startRadius: 0, endRadius: 500)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Settings")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(AppTheme.primaryGradient)
                        Text("Configure and optimize your environment")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Health Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("System Health")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            StatusIndicator(status: doctorStatus)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Homebrew Diagnostics")
                                    .font(.body.weight(.medium))
                                Text(doctorStatusMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Button(isRunningDoctor ? "Checking…" : "Run Doctor") {
                                Task { await runDoctor() }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isRunningDoctor)
                        }
                        .padding()
                        .appSurface()
                        
                        if !doctorOutput.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Doctor Output")
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                                
                                Text(doctorOutput)
                                    .font(.system(.caption, design: .monospaced))
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.black.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    
                    // Maintenance Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Maintenance")
                            .font(.headline)
                        
                        VStack(spacing: 12) {
                            SettingsActionRow(
                                title: "Update Homebrew",
                                subtitle: "Pull latest definitions. Go to Updates tab to install them.",
                                icon: "arrow.triangle.2.circlepath",
                                buttonTitle: "Update"
                            ) {
                                appState.appendLog(command: "brew update", line: "Checking for Homebrew updates...")
                                for await _ in appState.brewManager.run(["update"]) { }
                                await appState.bootstrap()
                            }
                            
                            SettingsActionRow(
                                title: "System Optimization",
                                subtitle: "Run a full health check and prune old cache versions.",
                                icon: "bolt.shield",
                                buttonTitle: "Optimize"
                            ) {
                                appState.appendLog(command: "brew optimize", line: "Starting system optimization...")
                                for await _ in appState.brewManager.run(["cleanup", "--prune=all"]) { }
                                for await _ in appState.brewManager.run(["doctor"]) { }
                                await runDoctor()
                            }
                            
                            SettingsActionRow(
                                title: "Cleanup Cache",
                                subtitle: "Remove all outdated downloads and old versions.",
                                icon: "trash",
                                buttonTitle: "Cleanup"
                            ) {
                                await appState.runCleanup()
                            }

                            Divider()
                                .opacity(0.1)

                            SettingsActionRow(
                                title: "Application Updates",
                                subtitle: "Check for new versions of OpenBrew.",
                                icon: "arrow.up.circle.fill",
                                buttonTitle: "Check for Updates"
                            ) {
                                appState.updater.checkForUpdates()
                            }

                            SettingsActionRow(
                                title: "Rebuild Catalogue",
                                subtitle: "Force a full refresh of the package catalogue from APIs.",
                                icon: "square.stack.3d.up.fill",
                                buttonTitle: "Rebuild"
                            ) {
                                appState.catalogueService.clearCache()
                                await appState.bootstrap()
                            }
                        }
                    }
                    
                    // Security Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Security")
                            .font(.headline)
                        
                        HStack(spacing: 16) {
                            Image(systemName: "lock.shield.fill")
                                .font(.title2)
                                .foregroundStyle(appState.hasFullDiskAccess ? .green : .orange)
                                .frame(width: 32)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Full Disk Access")
                                    .font(.body.weight(.medium))
                                Text(appState.hasFullDiskAccess ? "Permission granted. High performance mode active." : "Grant access to enable advanced cleanup features.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            if !appState.hasFullDiskAccess {
                                Button("Grant Access") {
                                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                                        NSWorkspace.shared.open(url)
                                    }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding()
                        .appSurface()
                    }
                    
                    // About
                    VStack(alignment: .center, spacing: 12) {
                        Image(nsImage: NSApp.applicationIconImage)
                            .resizable()
                            .frame(width: 64, height: 64)
                            .shadow(radius: 10)
                        
                        VStack(spacing: 4) {
                            Text("OpenBrew")
                                .font(.title3.bold())
                            Text("The Modern Homebrew GUI")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
                .padding(40)
            }
        }
    }
    
    private var doctorStatusMessage: String {
        switch doctorStatus {
        case .unknown: return "Run diagnostics to check for Homebrew issues."
        case .healthy: return "Your system is ready to brew."
        case .warning: return "Some minor issues found. Check output below."
        case .error: return "Critical issues detected that may affect performance."
        }
    }
    
    private func runDoctor() async {
        isRunningDoctor = true
        doctorOutput = ""
        
        let stream = appState.brewManager.run(["doctor"])
        var fullOutput = ""
        for await event in stream {
            if case .line(let line) = event {
                fullOutput += line + "\n"
            }
        }
        
        doctorOutput = fullOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if doctorOutput.contains("Your system is ready to brew") {
            doctorStatus = .healthy
        } else if doctorOutput.isEmpty {
            doctorStatus = .unknown
        } else {
            doctorStatus = .warning
        }
        
        isRunningDoctor = false
    }
}

private struct StatusIndicator: View {
    let status: SettingsView.HealthStatus
    
    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.2))
                .frame(width: 40, height: 40)
            
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
        }
    }
    
    private var color: Color {
        switch status {
        case .unknown: return .gray
        case .healthy: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
    
    private var icon: String {
        switch status {
        case .unknown: return "questionmark"
        case .healthy: return "checkmark"
        case .warning: return "exclamationmark.triangle"
        case .error: return "xmark.octagon"
        }
    }
}

private struct SettingsActionRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let buttonTitle: String
    let action: () async -> Void
    
    @State private var isLoading = false
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button {
                Task {
                    isLoading = true
                    await action()
                    isLoading = false
                }
            } label: {
                HStack(spacing: 8) {
                    if isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 16, height: 16)
                    } else {
                        Text(buttonTitle)
                    }
                }
                .frame(minWidth: 80, minHeight: 28)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .disabled(isLoading)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

