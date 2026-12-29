import SwiftUI
import Kingfisher
import Shimmer

struct PackageIconView: View {
    let package: Package
    let size: CGFloat
    
    @Environment(AppState.self) private var appState
    @State private var fallbackImage: NSImage? = nil
    
    var body: some View {
        Group {
            if let url = appState.iconService.iconURL(for: package) {
                KFImage(url)
                    .placeholder {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(Color.secondary.opacity(0.1))
                            .shimmering()
                    }
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            } else if let image = fallbackImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .transition(.opacity)
            } else {
                Image(systemName: package.kind == .cask ? "shippingbox.fill" : "terminal.fill")
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(package.kind == .cask ? AnyShapeStyle(AppTheme.accentBlue.gradient) : AnyShapeStyle(AppTheme.accentRed.gradient))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(package.kind == .cask ? AppTheme.accentBlue.opacity(0.1) : AppTheme.accentRed.opacity(0.1))
                    )
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .shadow(color: .black.opacity(0.1), radius: size * 0.1, x: 0, y: size * 0.05)
        .task(id: package.token) {
            if appState.iconService.iconURL(for: package) == nil {
                self.fallbackImage = await appState.iconService.icon(for: package)
            }
        }
    }
    
    private var cornerRadius: CGFloat {
        size * 0.223
    }
}

