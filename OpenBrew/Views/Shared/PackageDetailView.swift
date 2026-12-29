import SwiftUI

struct PackageDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let package: Package
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            ScrollView {
                VStack(spacing: 32) {
                    // Refined Header (App Store Style)
                    VStack(spacing: 16) {
                        PackageIconView(package: package, size: 64) // Large detail layout size
                            .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                        
                        VStack(spacing: 4) {
                            Text(package.name)
                                .font(.title2)
                                .fontWeight(.semibold)
                            
                            BadgeView(text: package.kind.rawValue.uppercased(), 
                                      color: package.kind == .cask ? .blue : .purple)
                        }
                    }
                    .padding(.top, 48)
                    
                    // Description
                    Text(package.desc)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    
                    // Info Grid
                    VStack(spacing: 1) {
                        InfoRow(label: "Version", value: package.version, isMonospaced: true)
                        Divider().padding(.leading, 16)
                        
                        HStack {
                            Text("Homepage")
                                .foregroundStyle(.secondary)
                                .font(.body)
                            Spacer()
                            Link(destination: URL(string: package.homepage) ?? URL(string: "https://brew.sh")!) {
                                Text(package.homepage.replacingOccurrences(of: "https://", with: ""))
                                    .fontWeight(.medium)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(16)
                    }
                    .appSurface()
                    
                    if let deps = package.dependencies, !deps.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Dependencies")
                                .font(.headline)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(deps, id: \.self) { dep in
                                        Text(dep)
                                            .font(.system(.caption, design: .monospaced))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.accentColor.opacity(0.1))
                                            .foregroundStyle(Color.accentColor)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }
                    
                    // Actions
                    InstallButton(package: package)
                        .controlSize(.large)
                        .padding(.bottom, 40)
                }
                .padding(.horizontal, 40)
            }
            .background(VisualEffectView(material: .sidebar, blendingMode: .behindWindow))
            
            // Custom Dismiss Button
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .resizable()
                    .frame(width: 22, height: 22)
                    .foregroundStyle(.secondary)
                    .symbolRenderingMode(.hierarchical)
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .frame(minWidth: 500, minHeight: 600)
    }
}

private struct InfoRow: View {
    let label: String
    let value: String
    var isMonospaced: Bool = false
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
                .font(.system(.body, design: .rounded))
            Spacer()
            Text(value)
                .font(isMonospaced ? .system(.body, design: .monospaced) : .system(.body, design: .rounded))
                .foregroundStyle(.primary)
                .fontWeight(.medium)
        }
        .padding(16)
    }
}
