import SwiftUI

struct BadgeView: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color == .accentColor ? AnyView(AppTheme.primaryGradient) : AnyView(color.opacity(0.15)))
            .foregroundStyle(color == .accentColor ? .white : color)
            .clipShape(Capsule())
    }
}
