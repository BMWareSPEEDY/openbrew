import SwiftUI
import ButtonKit

struct InstallButton: View {
    @Environment(AppState.self) private var appState
    let package: Package
    
    private var isInstalled: Bool {
        appState.installedPackageIds.contains(package.id)
    }
    
    var body: some View {
        VStack(spacing: 12) {
        AsyncButton {
            await appState.performOperation(package: package)
        } label: {
            HStack {
                Image(systemName: isInstalled ? "trash" : "arrow.down.circle")
                Text(isInstalled ? "Uninstall" : "Install")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .tint(isInstalled ? AppTheme.accentRed : AppTheme.accentBlue)
            
            if let op = appState.activeOperations[package.token] {
                VStack(alignment: .leading, spacing: 6) {
                    Text(op.currentStep)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 4)
                .transition(.opacity)
            }
        }
    }
}

