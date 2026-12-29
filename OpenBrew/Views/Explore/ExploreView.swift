import SwiftUI
import Shimmer
import DebouncedOnChange

struct ExploreView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @State private var selectedPackage: Package?
    
    var filteredPackages: [Package] {
        appState.filteredCatalogue
    }
    
    var body: some View {
        ZStack {
            AppTheme.crystalBackground().ignoresSafeArea()
            
            // Ambient glow
            RadialGradient(colors: [AppTheme.accentRed.opacity(0.05), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 600)
                .ignoresSafeArea()
            
            Group {
                if appState.isCatalogueLoading {
                    VStack(spacing: 32) {
                        LazyVStack(spacing: 16) {
                            ForEach(0..<8, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.secondary.opacity(0.1))
                                    .frame(height: 72)
                                    .shimmering()
                            }
                        }
                        .padding(.horizontal, 28)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = appState.catalogueError {
                    // ... error view (omitted for brevity in replacement but kept in file)
                    VStack(spacing: 16) {
                        Text("Couldn't load packages. Check your internet connection.")
                            .foregroundStyle(.secondary)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("Retry") {
                            Task { await appState.bootstrap() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 32) {
                            // Smart Suggestions
                            if searchText.isEmpty && !appState.recommendations.isEmpty {
                                SuggestionsSection()
                            }
                            
                            // All Packages / Search Results
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(searchText.isEmpty ? AppStrings.exploreAllPackages : AppStrings.exploreSearchResults)
                                        .font(.system(size: 24, weight: .black, design: .rounded))
                                        .foregroundStyle(AppTheme.primaryGradient)
                                    
                                    if appState.isSearching {
                                        ProgressView()
                                            .controlSize(.small)
                                            .padding(.leading, 8)
                                    }
                                    
                                    Spacer()
                                    
                                    Text("\(filteredPackages.count) TOTAL")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(.secondary.opacity(0.5))
                                }
                                .padding(.horizontal, 40)
                                
                                if filteredPackages.isEmpty && !appState.isSearching {
                                    EmptySearchResultsView(query: searchText)
                                } else {
                                    LazyVStack(spacing: 12) {
                                        ForEach(filteredPackages) { package in
                                            PackageRowView(package: package)
                                                .onTapGesture {
                                                    appState.selectedPackage = package
                                                }
                                        }
                                    }
                                    .padding(.horizontal, 28)
                                }
                            }
                        }
                        .padding(.vertical, 40)
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: Text(AppStrings.exploreSearchPlaceholder))
        .onChange(of: searchText, debounceTime: .milliseconds(300)) { query in
            appState.performSearch(query: query)
        }
        .task {
            await appState.bootstrap()
        }
    }
}

private struct SuggestionsSection: View {
    @Environment(AppState.self) private var appState
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Smart Suggestions")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.primaryGradient)
                Spacer()
                Text("DISCOVER NEW TOOLS")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(.secondary.opacity(0.5))
            }
            .padding(.horizontal, 40)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(appState.recommendations) { package in
                        SuggestionCard(package: package)
                            .onTapGesture {
                                appState.selectedPackage = package
                            }
                    }
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 4)
            }
        }
    }
}

private struct EmptySearchResultsView: View {
    let query: String
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text(AppStrings.exploreNoResults(query))
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }
}

