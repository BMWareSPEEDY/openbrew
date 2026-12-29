import SwiftUI

struct AppTheme {
    static let accentBlue = Color("ThemeBlue")
    static let accentRed = Color("ThemeRed")
    static let background = Color("ThemeBackground")
    
    // Premium Gradients
    static let primaryGradient = LinearGradient(
        colors: [accentBlue, accentRed],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let vibrantGradient = LinearGradient(
        colors: [accentBlue.opacity(0.9), accentRed.opacity(0.8), Color.orange.opacity(0.4)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // Glassmorphism System
    static func crystalBackground() -> some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .withinWindow)
            background.opacity(0.4)
        }
    }

    
    static let glassBorder = Color.white.opacity(0.15)
    static let glassShadow = Color.black.opacity(0.2)
    
    static func surface(_ cornerRadius: CGFloat = 16) -> some ViewModifier {
        SurfaceModifier(cornerRadius: cornerRadius)
    }
}

struct SurfaceModifier: ViewModifier {
    let cornerRadius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .background(AppTheme.crystalBackground())
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(AppTheme.glassBorder, lineWidth: 0.5)
            )
            .shadow(color: AppTheme.glassShadow, radius: 10, x: 0, y: 5)
    }
}

extension View {
    func appSurface(_ cornerRadius: CGFloat = 16) -> some View {
        self.modifier(SurfaceModifier(cornerRadius: cornerRadius))
    }
    
    func premiumCard() -> some View {
        self
            .padding()
            .appSurface()
            .transition(.asymmetric(
                insertion: .scale(scale: 0.95, anchor: .center).combined(with: .opacity),
                removal: .opacity
            ))
    }
}
