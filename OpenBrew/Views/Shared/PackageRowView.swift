import SwiftUI

struct PackageRowView: View {
    @Environment(AppState.self) private var appState
    let package: Package
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            PackageIconView(package: package, size: 32) // Crisp list dimension
            
            VStack(alignment: .leading, spacing: 2) {
                Text(package.name)
                    .font(.body)
                    .fontWeight(.medium)
                Text(package.desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            
            VStack(alignment: .trailing, spacing: 6) {
                BadgeView(text: package.kind.rawValue.uppercased(), 
                          color: package.kind == .cask ? .blue : .purple)
                
                Text(package.version)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isHovered ? Color.primary.opacity(0.05) : Color.clear)
        )
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isHovered)
        .contextMenu {
            Button {
                Task { await appState.performOperation(package: package) }
            } label: {
                Label(appState.installedPackageIds.contains(package.id) ? "Uninstall" : "Install", 
                      systemImage: appState.installedPackageIds.contains(package.id) ? "trash" : "arrow.down.circle")
            }
            
            Divider()
            
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(package.token, forType: .string)
            } label: {
                Label("Copy Token", systemImage: "doc.on.doc")
            }
            
            if let url = URL(string: package.homepage) {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Label("Open Homepage", systemImage: "safari")
                }
            }
        }
    }
}
