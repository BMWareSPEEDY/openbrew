import SwiftUI

struct ConsoleDrawer: View {
    @Environment(AppState.self) private var appState
    @Binding var isPresented: Bool
    @Binding var height: CGFloat
    @State private var scrollOffset: CGFloat = 0
    @State private var isAtBottom: Bool = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Visual Separator / Drag Handle
            VStack(spacing: 0) {
                Divider()
                ZStack {
                    Color(nsColor: .windowBackgroundColor)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.primary.opacity(0.2))
                        .frame(width: 36, height: 4)
                }
                .frame(height: 12)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let delta = value.translation.height
                            let newHeight = height - delta
                            if newHeight > 80 {
                                height = newHeight
                            }
                        }
                )
                .onHover { inside in
                    if inside { NSWorkspace.shared.setCursor(.resizeUpDown) }
                    else { NSCursor.arrow.set() }
                }
            }
            
            // Toolbar
            HStack {
                Label("Console Output", systemImage: "terminal.fill")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button(action: { appState.clearLog() }) {
                    Label("Clear", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                
                Button(action: { isPresented = false }) {
                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(nsColor: .windowBackgroundColor))
            
            Divider()
            
            // Log Area
            ZStack(alignment: .bottomTrailing) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            ForEach(appState.consoleLog) { entry in
                                ConsoleLineView(entry: entry)
                                    .id(entry.id)
                            }
                        }
                        .padding(12)
                        .background(
                            GeometryReader { _ in
                                Color.clear
                            }
                        )
                    }
                    .background(VisualEffectView(material: .contentBackground, blendingMode: .withinWindow))
                    .onChange(of: appState.consoleLog.count) {
                        Task { @MainActor in
                            if isAtBottom, let last = appState.consoleLog.last {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    proxy.scrollTo(last.id, anchor: .bottom)
                                }
                            }
                        }
                    }
                    
                    if !isAtBottom {
                        Button {
                            isAtBottom = true
                            if let last = appState.consoleLog.last {
                                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        } label: {
                            Label("Jump to Latest", systemImage: "arrow.down")
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.thinMaterial)
                                .clipShape(Capsule())
                                .shadow(radius: 4)
                        }
                        .padding(16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
        .frame(height: height)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

struct ConsoleLineView: View {
    let entry: ConsoleEntry
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(entry.timestamp, style: .time)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 70, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.line)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(entry.isError ? .red : .primary)
                    .textSelection(.enabled)
                    .lineSpacing(2)
            }
        }
    }
}

extension NSWorkspace {
    func setCursor(_ cursor: NSCursor) {
        cursor.set()
    }
}
