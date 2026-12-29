import SwiftUI

struct SuggestionCard: View {
    let package: Package
    @Environment(AppState.self) private var appState
    @State private var isHovered = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Icon & Badge
            HStack {
                PackageIconView(package: package, size: 40)
                Spacer()
                Text(package.kind == .cask ? "CASK" : "FORM")
                    .font(.system(size: 8, weight: .black))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(package.kind == .cask ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                    .foregroundStyle(package.kind == .cask ? .red : .blue)
                    .clipShape(Capsule())
            }
            
            // Text
            VStack(alignment: .leading, spacing: 4) {
                Text(package.name)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .lineLimit(1)
                
                Text(package.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(height: 32, alignment: .top)
            }
        }
        .padding(16)
        .frame(width: 180)
        .appSurface()
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .onHover { isHovered = $0 }
        .animation(.spring(response: 0.3), value: isHovered)
    }
}
