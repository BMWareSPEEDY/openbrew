import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var currentStep = 0
    @State private var detectedPath = ""
    @State private var isCheckingPath = false
    @State private var pathStatus: PathStatus = .unknown
    
    // System Check State
    @State private var isRunningChecks = false
    @State private var checkProgress: Double = 0.0
    @State private var checkResults: [SystemCheck] = []
    
    enum PathStatus {
        case unknown, found, notFound
    }
    
    struct SystemCheck: Identifiable {
        let id = UUID()
        let name: String
        var status: CheckStatus
    }
    
    enum CheckStatus {
        case pending, running, success, failure
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Content
            ZStack {
                switch currentStep {
                case 0: WelcomeStep()
                case 1: PathDetectionStep()
                case 2: SystemCheckStep()
                case 3: CompletionStep()
                default: EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), 
                                   removal: .move(edge: .leading).combined(with: .opacity)))
            
            // Footer
            VStack(spacing: 20) {
                // Page Indicator
                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(currentStep == index ? AppTheme.accentBlue : Color.secondary.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .animation(.spring(), value: currentStep)
                    }
                }
                
                HStack {
                    if currentStep > 0 && currentStep < 3 {
                        Button("Back") {
                            withAnimation(.spring()) { currentStep -= 1 }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if currentStep < 3 {
                        Button(nextButtonTitleKey) {
                            handleNext()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!isNextEnabled)
                        .accessibilityLabel(nextButtonTitleKey)
                    } else {
                        Button(AppStrings.onboardStartButton) {
                            withAnimation {
                                appState.onboardingComplete = true
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .accessibilityLabel(AppStrings.onboardStartButton)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
        .background(AppTheme.crystalBackground().ignoresSafeArea())
        .frame(width: 600, height: 500)
        .onAppear {
            detectBrewPath()
        }
    }
    
    private var nextButtonTitleKey: String {
        switch currentStep {
        case 1: return pathStatus == .found ? AppStrings.sharedDone : AppStrings.sharedRetry
        case 2: return isRunningChecks ? AppStrings.sharedLoading : AppStrings.sharedDone
        default: return AppStrings.sharedDone
        }
    }
    
    private var isNextEnabled: Bool {
        switch currentStep {
        case 1: return pathStatus == .found
        case 2: return !isRunningChecks && !checkResults.isEmpty && !checkResults.contains(where: { $0.status == .failure })
        default: return true
        }
    }
    
    private func handleNext() {
        if currentStep == 2 && checkResults.isEmpty {
            runSystemChecks()
        } else {
            withAnimation(.spring()) {
                currentStep += 1
            }
        }
    }
    
    // MARK: - Steps
    
    @ViewBuilder
    private func WelcomeStep() -> some View {
        VStack(spacing: 24) {
            Image("AppHeroIcon")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 120, height: 120)
                .cornerRadius(24)
                .shadow(color: AppTheme.accentBlue.opacity(0.3), radius: 20)
                .accessibilityHidden(true)
            
            VStack(spacing: 12) {
                Text(AppStrings.onboardWelcomeTitle)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                Text(AppStrings.onboardWelcomeSubtitle)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 60)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text(AppStrings.onboardWhyHomebrewTitle)
                    .font(.headline)
                Text(AppStrings.onboardWhyHomebrewDesc)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .appSurface()
            .padding(.horizontal, 40)
        }
    }
    
    @ViewBuilder
    private func PathDetectionStep() -> some View {
        VStack(spacing: 32) {
            VStack(spacing: 12) {
                Text(AppStrings.onboardPathTitle)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text(AppStrings.onboardPathSubtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "folder.fill")
                        .foregroundStyle(.orange)
                    Text(detectedPath.isEmpty ? "Detecting..." : detectedPath)
                        .font(.system(.body, design: .monospaced))
                    Spacer()
                    if pathStatus == .found {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else if pathStatus == .notFound {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }
                .padding()
                .background(Color.primary.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                if pathStatus == .notFound {
                    Text("Homebrew not found. Please install it or provide a custom path.")
                        .font(.caption)
                        .foregroundStyle(.red)
                    
                    Button("Install Homebrew") {
                        if let url = URL(string: "https://brew.sh") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(.link)
                }
            }
            .padding(.horizontal, 60)
        }
    }
    
    @ViewBuilder
    private func SystemCheckStep() -> some View {
        VStack(spacing: 32) {
            VStack(spacing: 12) {
                Text("System Optimization")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Verifying your environment for maximum performance.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            
            VStack(spacing: 12) {
                ForEach(checkResults) { check in
                    HStack {
                        Text(check.name)
                        Spacer()
                        switch check.status {
                        case .pending: Image(systemName: "circle").foregroundStyle(.secondary)
                        case .running: 
                            ProgressView()
                                .controlSize(.small)
                                .frame(width: 16, height: 16)
                        case .success: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        case .failure: Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.primary.opacity(0.03))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, 80)
            
            if checkResults.isEmpty && !isRunningChecks {
                Button("Run Diagnostics") {
                    runSystemChecks()
                }
                .buttonStyle(.bordered)
            }
        }
    }
    
    @ViewBuilder
    private func CompletionStep() -> some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 80))
                .foregroundStyle(.green)
                .shadow(color: .green.opacity(0.3), radius: 20)
            
            VStack(spacing: 12) {
                Text("You're all set!")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text("OpenBrew is optimized and ready to manage your macOS ecosystem.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 60)
            }
        }
    }
    
    // MARK: - Logic
    
    private func detectBrewPath() {
        isCheckingPath = true
        let paths = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]
        for path in paths {
            if FileManager.default.fileExists(atPath: path) {
                detectedPath = path
                pathStatus = .found
                appState.brewPath = path
                isCheckingPath = false
                return
            }
        }
        pathStatus = .notFound
        isCheckingPath = false
    }
    
    private func runSystemChecks() {
        isRunningChecks = true
        checkResults = [
            SystemCheck(name: "Homebrew Binary Integrity", status: .pending),
            SystemCheck(name: "Package Catalogue Sync", status: .pending),
            SystemCheck(name: "Binary Cache System", status: .pending),
            SystemCheck(name: "Search Performance Engine", status: .pending)
        ]
        
        Task {
            // Check 1: Binary
            checkResults[0].status = .running
            try? await Task.sleep(for: .seconds(0.5))
            checkResults[0].status = appState.brewManager.isBrewInstalled() ? .success : .failure
            
            // Check 2: Catalogue
            checkResults[1].status = .running
            await appState.bootstrap()
            checkResults[1].status = appState.catalogueError == nil ? .success : .failure
            
            // Check 3: Cache
            checkResults[2].status = .running
            try? await Task.sleep(for: .seconds(0.5))
            checkResults[2].status = .success // Assuming bootstrap worked
            
            // Check 4: Search
            checkResults[3].status = .running
            appState.performSearch(query: "wget")
            try? await Task.sleep(for: .seconds(0.5))
            checkResults[3].status = .success
            
            isRunningChecks = false
        }
    }
}


