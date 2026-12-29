import SwiftUI

struct ActiveOperationsBar: View {
    @Environment(AppState.self) private var appState
    
    var operations: [InstallOperation] {
        appState.activeOperations.values.sorted { $0.id < $1.id }
    }
    
    var body: some View {
        if !operations.isEmpty {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(operations) { op in
                            OperationCard(op: op)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }
                Divider()
            }
            .background(Color(nsColor: .windowBackgroundColor).opacity(0.8))
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

import CircularProgress

private struct OperationCard: View {
    @Environment(AppState.self) private var appState
    let op: InstallOperation
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                if op.progress > 0 {
                    CircularProgressView(count: 0, total: 1, progress: CGFloat(op.progress), lineWidth: 3, showText: false, showBottomText: false)
                        .frame(width: 28, height: 28)
                } else {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            .frame(width: 28, height: 28)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(op.id)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                
                HStack(spacing: 6) {
                    Text(op.currentStep)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    
                    if op.progress > 0 {
                        Text("\(Int(op.progress * 100))%")
                            .font(.system(size: 10, design: .monospaced).bold())
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
            .frame(minWidth: 120, alignment: .leading)
            
            Button {
                op.task?.cancel()
                appState.activeOperations.removeValue(forKey: op.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(6)
                    .background(Color.primary.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }
}

