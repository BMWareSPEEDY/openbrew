# OpenBrew — MVP Specification

> **Version:** 1.0.0-mvp  
> **Platform:** macOS 15 Sequoia+  
> **Distribution:** Direct download / GitHub Releases  
> **Language:** Swift 5.9+, SwiftUI  
> **Architecture:** @Observable, async/await, AsyncStream  
> **License:** MIT

---

## Table of Contents

1. [Project Philosophy](#1-project-philosophy)
2. [What This App Is](#2-what-this-app-is)
3. [What This App Is NOT](#3-what-this-app-is-not)
4. [MVP Feature Scope](#4-mvp-feature-scope)
5. [Deferred / Post-MVP Features](#5-deferred--post-mvp-features)
6. [Architecture](#6-architecture)
7. [File & Folder Structure](#7-file--folder-structure)
8. [Core Services](#8-core-services)
9. [Data Models](#9-data-models)
10. [UI Design System](#10-ui-design-system)
11. [Views & Navigation](#11-views--navigation)
12. [Console Drawer](#12-console-drawer)
13. [Onboarding Flow](#13-onboarding-flow)
14. [Error Handling](#14-error-handling)
15. [Performance Rules](#15-performance-rules)
16. [Open Source Standards](#16-open-source-standards)
17. [Testing Checklist](#17-testing-checklist)
18. [Hard Rules — Never Break These](#18-hard-rules--never-break-these)

---

## 1. Project Philosophy

OpenBrew is a **public utility**, not a product. It exists to make Homebrew accessible to macOS users who are uncomfortable with the terminal, while staying completely transparent and extensible for those who are not.

**Core values:**
- **Transparency first.** Every shell command the app runs is visible to the user in the console drawer. Nothing hidden, nothing magical.
- **Native or nothing.** No Electron, no web views, no third-party UI frameworks. Pure SwiftUI, SF Symbols, and platform conventions.
- **Zero friction contribution.** No external dependencies, no build scripts, no proprietary tooling. Clone + open in Xcode = working app.
- **Homebrew is the source of truth.** OpenBrew is a GUI skin over Homebrew, not a reimplementation. Never replicate Homebrew logic in Swift — always delegate to the CLI.

---

## 2. What This App Is

- A native macOS GUI for discovering, installing, updating, and removing Homebrew casks and formulae.
- A real-time window into what Homebrew is doing, via a live console drawer.
- A gentle onboarding experience for users who don't have Homebrew installed yet.
- An open-source community project where contributors can trust the codebase to be simple and readable.

---

## 3. What This App Is NOT

- **Not a Homebrew replacement.** Do not re-implement `brew` logic in Swift. Shell out to `brew` for everything.
- **Not a package manager itself.** OpenBrew cannot install packages without Homebrew present.
- **Not a sandboxed app.** Do not attempt Mac App Store distribution in MVP — `Foundation.Process` shell execution requires unsandboxed entitlements.
- **Not a web app.** No WKWebView, no HTML rendering, no JavaScript bridges.
- **Not opinionated about what users install.** No curation, no featured packages, no editorial picks in MVP.
- **Not a system tool.** Do not request elevated privileges (sudo) proactively. If a brew command requires sudo, let the terminal prompt handle it naturally.
- **Not a background daemon.** No Launch Agents, no background refresh, no push notifications.

---

## 4. MVP Feature Scope

These are the only features to be built for v1.0. Do not scope creep.

### 4.1 Onboarding
- On first launch, detect whether Homebrew is installed by checking for `/opt/homebrew/bin/brew` (Apple Silicon) and `/usr/local/bin/brew` (Intel).
- If Homebrew is missing, show a full-screen onboarding view explaining what Homebrew is and offering to install it.
- The install button runs `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"` via `BrewManager` and streams output to an inline console within the onboarding view.
- Detect whether Xcode Command Line Tools are present (`xcode-select -p`). If not, inform the user they will be installed as part of Homebrew setup.
- After successful install, transition to the main app without requiring a restart.
- Store a `hasCompletedOnboarding` flag in `UserDefaults`.

### 4.2 Explore
- Full-screen searchable list of all available Homebrew casks and formulae.
- Data sourced from the Homebrew JSON API:
  - Casks: `https://formulae.brew.sh/api/casks.json`
  - Formulae: `https://formulae.brew.sh/api/formula.json`
- Load both endpoints concurrently on launch using `async let`.
- Cache responses to `~/Library/Caches/OpenBrew/casks.json` and `~/Library/Caches/OpenBrew/formula.json` with a timestamp. Serve cache on launch; refresh in background if older than 24 hours.
- Search filters the in-memory array by `name`, `token`, and `desc` fields. No additional network calls for search.
- Each package row shows:
  - App icon (see Icon Resolution below)
  - Package name (display name for casks, token for formulae)
  - One-line description
  - Install button (or "Installed" badge if already present)
  - Cask vs Formula badge
- Tapping a row opens a detail sheet with:
  - Full description
  - Homepage URL (opens in default browser)
  - Version
  - Install / Uninstall button
  - "View on formulae.brew.sh" link
- Default sort: alphabetical by name. No custom sort in MVP.

### 4.3 Installed
- Lists all currently installed casks (`brew list --casks`) and formulae (`brew list --formula`), run concurrently on launch and on returning to this tab.
- Each row shows name, installed version, and an Uninstall button.
- Uninstall runs `brew uninstall <token>` and removes the entry from the list on success.
- No bulk-uninstall in MVP.

### 4.4 Updates
- On tab appearance, runs `brew outdated --json` to fetch a list of outdated packages.
- Shows a list of packages with current version → available version.
- "Update All" button at the top runs `brew upgrade` for all outdated packages.
- Individual "Update" button per row runs `brew upgrade <token>`.
- All upgrade operations stream live output to the global console drawer.
- After completion, re-runs `brew outdated --json` to refresh the list.

### 4.5 Console Drawer
- A resizable panel anchored to the bottom of the app window.
- Toggleable via a toolbar button (SF Symbol: `terminal`) and keyboard shortcut `⌘⌥C`.
- Displays a single scrolling log of all `brew` command output, newest at the bottom.
- Auto-scrolls to bottom when new output arrives (unless the user has manually scrolled up).
- Each log entry is prefixed with a timestamp (`HH:mm:ss`) and the command that produced it.
- "Clear" button clears the log.
- Text is selectable and copyable.
- Monospaced font (`SF Mono` or system monospace fallback).
- Default height: 200pt. User-resizable by dragging the top edge. Min height: 80pt. Max height: 50% of window height.
- Persists open/closed state in `UserDefaults`.

### 4.6 Icon Resolution
Icons are resolved in priority order. Cache resolved icons to `~/Library/Caches/OpenBrew/icons/<token>` indefinitely (they rarely change).

1. **Installed app icon:** If the cask is installed, find the `.app` bundle in `/Applications/` and extract its icon via `NSWorkspace.shared.icon(forFile:)`.
2. **Bundle artifact name:** Parse the cask's `artifacts` field from `brew info --json=v2 <token>` to find the `.app` name, then look it up in `/Applications/` even before running the install.
3. **Fallback — SF Symbol:** `shippingbox.fill` for casks, `terminal.fill` for formulae. Tinted with the app's accent color.

Do NOT attempt to scrape homepages for icons in MVP. This was considered and deferred — too unreliable and slow.

---

## 5. Deferred / Post-MVP Features

Do not build these in v1.0. Log them as GitHub Issues with the `post-mvp` label.

- Tap management (add/remove/list taps)
- Pinning package versions
- `brew doctor` / Maintenance tab GUI
- Per-package console tabs (MVP uses a single global stream)
- Package categories / curated collections
- Sorting and filtering in Explore (beyond search)
- Bulk install from a list / Brewfile import
- Dark/Light mode toggle (respect system setting — do not add a manual toggle)
- Auto-update check for OpenBrew itself
- Menu bar icon / background mode
- Homebrew analytics opt-out toggle
- Homepage icon scraping
- iCloud sync of installed package lists
- Sparkle auto-updater integration

---

## 6. Architecture

### 6.1 State Management

Use `@Observable` (Swift 5.9 macro, not `ObservableObject`). Single root `AppState` injected via `.environment(appState)` at the `WindowGroup` level.

```
AppState (@Observable)
├── catalogueService: CatalogueService
├── brewManager: BrewManager
├── iconService: IconService
├── consoleLog: [ConsoleEntry]        ← global console output
├── installedPackages: [Package]
├── outdatedPackages: [OutdatedPackage]
├── activeOperations: [String: Task]  ← keyed by package token
└── onboardingComplete: Bool
```

Child views observe only the properties they use. Never pass the entire `AppState` as a parameter — use `@Environment(AppState.self)` or pass specific sub-objects.

### 6.2 Concurrency Model

- All `brew` commands run via `BrewManager`, which wraps `Foundation.Process` + `Pipe` in `AsyncStream<String>`.
- Each operation is a `Task<Void, Never>` stored in `AppState.activeOperations`. Key = package token. This enables per-package cancellation and prevents duplicate installs.
- The catalogue fetch uses `async let` for concurrent network calls and must run on a background `Task`. Never on the main actor.
- JSON parsing of the catalogue (~10MB combined) happens off the main thread using a detached `Task` or `@globalActor`.
- UI updates always hop back to `@MainActor` via `await MainActor.run { }` or `@MainActor` function annotations.

### 6.3 No External Dependencies

Zero Swift Package Manager dependencies in MVP. This is a hard rule for open-source contribution health. Everything uses Apple frameworks only:
- `SwiftUI` — UI
- `Foundation` — networking, JSON, file I/O, Process
- `AppKit` — window management, NSWorkspace for app icons
- `OSLog` — internal logging (not user-facing)

---

## 7. File & Folder Structure

```
OpenBrew/
├── OpenBrew.xcodeproj
├── OpenBrew/
│   ├── App/
│   │   ├── OpenBrewApp.swift          # @main, WindowGroup, .environment(appState)
│   │   └── AppState.swift             # Root @Observable state container
│   │
│   ├── Core/
│   │   ├── BrewManager.swift          # Process execution, AsyncStream output
│   │   ├── CatalogueService.swift     # formulae.brew.sh fetch, disk cache
│   │   └── IconService.swift          # Icon resolution pipeline + disk cache
│   │
│   ├── Models/
│   │   ├── Package.swift              # Unified Cask + Formula model
│   │   ├── OutdatedPackage.swift      # brew outdated --json response model
│   │   ├── InstallOperation.swift     # Tracks active Task + status per package
│   │   └── ConsoleEntry.swift         # Timestamped log line model
│   │
│   ├── Views/
│   │   ├── Root/
│   │   │   ├── ContentView.swift      # NavigationSplitView root
│   │   │   └── SidebarView.swift      # Sidebar nav list
│   │   ├── Explore/
│   │   │   ├── ExploreView.swift
│   │   │   ├── PackageRowView.swift
│   │   │   └── PackageDetailView.swift
│   │   ├── Installed/
│   │   │   ├── InstalledView.swift
│   │   │   └── InstalledRowView.swift
│   │   ├── Updates/
│   │   │   └── UpdatesView.swift
│   │   ├── Console/
│   │   │   └── ConsoleDrawer.swift
│   │   ├── Onboarding/
│   │   │   └── OnboardingView.swift
│   │   └── Shared/
│   │       ├── PackageIconView.swift  # Async icon loader + fallback
│   │       ├── InstallButton.swift    # Reusable install/uninstall button
│   │       └── BadgeView.swift        # Cask/Formula/Installed badges
│   │
│   └── Resources/
│       └── Assets.xcassets
│
├── LICENSE
├── README.md
├── CONTRIBUTING.md
├── .gitignore
└── .github/
    └── workflows/
        └── build.yml                  # Xcode build check CI
```

---

## 8. Core Services

### 8.1 BrewManager

Responsible for all shell execution. Never call `Process` from anywhere else in the codebase.

```swift
// Key public API (implement these exactly)

// Run a command and stream output line by line
func run(_ arguments: [String]) -> AsyncStream<String>

// Run a command and return the full output string when complete
func runAndCollect(_ arguments: [String]) async throws -> String

// Check if Homebrew is installed
func isBrewInstalled() -> Bool

// Resolved path to brew binary
var brewPath: String { get }  // "/opt/homebrew/bin/brew" or "/usr/local/bin/brew"
```

**Implementation notes:**
- Resolve brew path once at init. Check Apple Silicon path first, then Intel.
- `run()` creates a `Process` with a `Pipe` on stdout and stderr merged. Reads output line by line in a loop and yields each line into the `AsyncStream`.
- Every line yielded by `run()` must also be appended to `AppState.consoleLog` on the main actor. This is how the console drawer gets populated — `BrewManager` is the single source.
- On `Process` termination, check `terminationStatus`. Non-zero = throw or yield a special error line to the stream.
- Never hardcode `/bin/bash` — use `brewPath` for brew commands and `/usr/bin/env` for system utilities.
- Set `HOMEBREW_NO_AUTO_UPDATE=1` in the process environment for all non-update commands to prevent Homebrew auto-updating mid-operation.

### 8.2 CatalogueService

Manages fetching and caching the full package catalogue.

```swift
// Key public API

// Load catalogue (from cache if fresh, else network)
func loadCatalogue() async throws -> [Package]

// Force refresh from network
func refreshCatalogue() async throws -> [Package]

// Filter in memory — no async needed
func search(_ query: String, in packages: [Package]) -> [Package]
```

**Implementation notes:**
- Fetch `casks.json` and `formula.json` concurrently with `async let`.
- Cache directory: `~/Library/Caches/OpenBrew/`. Create it if it doesn't exist.
- Cache validity: 24 hours. Check `modificationDate` of the cached file.
- On launch: serve cache immediately (even if stale) so the UI is populated instantly, then refresh in the background if stale.
- Parse JSON off the main thread. Use `JSONDecoder` with a background `Task`.
- Search is case-insensitive and matches against `name`, `token`, and `desc`. Use `localizedCaseInsensitiveContains`.

### 8.3 IconService

Resolves and caches package icons asynchronously.

```swift
// Key public API

// Returns NSImage? — always async, may return nil
func icon(for package: Package) async -> NSImage?
```

**Implementation notes:**
- Check disk cache first (`~/Library/Caches/OpenBrew/icons/<token>.png`). If present, decode and return immediately.
- Resolution order:
  1. If installed: `NSWorkspace.shared.icon(forFile: "/Applications/<AppName>.app")`
  2. Check `brew info --json=v2 <token>` artifacts for `.app` name → look in `/Applications/`
  3. Return `nil` (caller uses SF Symbol fallback)
- Save resolved `NSImage` to disk cache as PNG.
- Never block the main thread. Always call from a background task.
- Rate-limit `brew info` calls — only fire them for packages currently visible on screen, not for the entire catalogue at load time.

---

## 9. Data Models

### Package

```swift
struct Package: Identifiable, Hashable, Codable {
    let id: String           // = token
    let token: String        // Homebrew identifier (e.g. "visual-studio-code")
    let name: String         // Display name (e.g. "Visual Studio Code")
    let desc: String         // One-line description
    let homepage: String     // Package homepage URL
    let version: String      // Latest available version
    let kind: PackageKind    // .cask or .formula
    var isInstalled: Bool    // Resolved at runtime, not from API
}

enum PackageKind: String, Codable {
    case cask
    case formula
}
```

### OutdatedPackage

```swift
struct OutdatedPackage: Identifiable, Codable {
    let id: String           // = name
    let name: String
    let installedVersions: [String]
    let currentVersion: String
    let kind: PackageKind
}
```

### ConsoleEntry

```swift
struct ConsoleEntry: Identifiable {
    let id: UUID
    let timestamp: Date
    let command: String      // The brew command that produced this line
    let line: String         // The raw output line
}
```

### InstallOperation

```swift
struct InstallOperation: Identifiable {
    let id: String           // = package token
    var status: OperationStatus
    var task: Task<Void, Never>?
}

enum OperationStatus {
    case pending
    case running
    case succeeded
    case failed(String)     // error message
}
```

---

## 10. UI Design System

OpenBrew should be indistinguishable from a first-party Apple utility. When in doubt, look at how **System Preferences**, **App Store**, or **Activity Monitor** handle a similar pattern — and do that.

### 10.1 Window

- Minimum window size: `900 × 600 pt`
- Default window size: `1100 × 720 pt`
- Use `NavigationSplitView` as the root layout. Sidebar + Detail only (no triple-column in MVP).
- The console drawer lives below the detail area, inside the main window. It is NOT a separate panel or sheet.

### 10.2 Colors

Do not define a custom color palette in MVP. Use only semantic system colors so the app respects light/dark mode automatically.

| Use | Color |
|-----|-------|
| Primary text | `.primary` |
| Secondary text | `.secondary` |
| Sidebar background | `NSColor.windowBackgroundColor` (automatic) |
| Accent (buttons, badges, highlights) | App accent color (system default blue unless user changes it in System Settings) |
| Install button | `.accentColor` |
| Uninstall button | `.red` |
| Installed badge | `.green` |
| Cask badge | `.blue` (opacity 0.15 bg, `.blue` text) |
| Formula badge | `.purple` (opacity 0.15 bg, `.purple` text) |
| Console background | `Color(nsColor: .textBackgroundColor)` |
| Console text | `.primary` |
| Console timestamp | `.secondary` |

**Never hardcode hex colors.** The app must look correct in both Light and Dark mode without any conditional logic.

### 10.3 Typography

All typography uses the system font (`SF Pro`). Do not import or bundle any custom fonts.

| Element | Font |
|---------|------|
| Package name in row | `.body` weight `.medium` |
| Description in row | `.caption` weight `.regular` color `.secondary` |
| Detail view title | `.title2` weight `.semibold` |
| Detail view description | `.body` |
| Version strings | `.caption` `.monospacedDigit()` |
| Sidebar labels | `.body` (SwiftUI `Label` default) |
| Console output | `.system(.caption, design: .monospaced)` |
| Console timestamp | `.system(.caption2, design: .monospaced)` color `.secondary` |
| Section headers | `.caption` `.uppercased()` color `.secondary` |
| Onboarding headline | `.largeTitle` weight `.bold` |
| Onboarding subheadline | `.title3` color `.secondary` |

### 10.4 Spacing & Layout

Follow the 8pt grid. All padding values should be multiples of 4 or 8.

| Element | Value |
|---------|-------|
| Package row padding (vertical) | `8pt` |
| Package row padding (horizontal) | `16pt` |
| Package icon size (list row) | `32 × 32 pt` |
| Package icon size (detail view) | `64 × 64 pt` |
| Package icon corner radius | `8pt` (matches macOS app icon style) |
| Badge padding | `4pt vertical, 8pt horizontal` |
| Badge corner radius | `4pt` |
| Console drawer handle height | `4pt` |
| Sidebar width | Default SwiftUI `NavigationSplitView` column width (do not override) |
| Detail view content max width | `640pt` (centered with `frame(maxWidth: 640)`) |
| Section spacing | `24pt` |

### 10.5 SF Symbols

Use SF Symbols 5 (available on macOS 15). Always use the `rendering: .hierarchical` or `.multicolor` variants where appropriate to match system aesthetics.

| UI Element | Symbol |
|-----------|--------|
| Explore tab | `safari` |
| Installed tab | `tray.full` |
| Updates tab | `arrow.triangle.2.circlepath` |
| Console toggle | `terminal` |
| Cask package | `shippingbox` |
| Formula package | `terminal.fill` |
| Install | `arrow.down.circle` |
| Uninstall | `trash` |
| Update | `arrow.up.circle` |
| Update all | `arrow.up.circle.fill` |
| Homebrew (onboarding) | `cup.and.saucer.fill` (closest native match) |
| Search | `magnifyingglass` |
| Clear console | `xmark.circle` |
| Loading spinner | `ProgressView()` (native) |
| Outdated badge | `exclamationmark.circle.fill` tinted `.orange` |

### 10.6 Animation

- Use `.animation(.easeInOut(duration: 0.2), value:)` for state-driven transitions.
- Install button should animate between states: idle → loading spinner → success checkmark (`.checkmark.circle.fill`) → installed badge. Duration: 0.3s per transition.
- Console drawer open/close: `.animation(.spring(response: 0.3, dampingFraction: 0.8))`.
- Do not use `withAnimation` blocks longer than one state change — keep animations scoped.
- No decorative animations. Every animation must communicate state.

### 10.7 Interaction States

Every interactive element must have a clear disabled state and loading state.

- Install button while installing: show `ProgressView()` spinner, button disabled, label "Installing…"
- Install button while another operation is running for same package: disabled, label "Busy"
- Install button after success: label "Installed" with `.checkmark.circle.fill`, tinted green, non-interactive for 2 seconds then transitions to normal installed state
- Uninstall button while uninstalling: `ProgressView()`, disabled, label "Removing…"
- "Update All" button while upgrading: disabled, `ProgressView()`, label "Updating…"

---

## 11. Views & Navigation

### 11.1 Root Layout — ContentView

```
NavigationSplitView
├── Sidebar (SidebarView)
│   ├── Label("Explore", systemImage: "safari")
│   ├── Label("Installed", systemImage: "tray.full")
│   └── Label("Updates", systemImage: "arrow.triangle.2.circlepath")
│       └── Badge showing outdated count (if > 0)
└── Detail
    ├── ExploreView         (default selection)
    ├── InstalledView
    └── UpdatesView
    └── [ConsoleDrawer pinned to bottom]
```

The sidebar selection drives `@State var selectedTab: AppTab` in `ContentView`.

### 11.2 ExploreView

- Full-height `List` with `searchable(text: $searchText)` modifier.
- Search is debounced: wait 200ms after last keystroke before filtering. Prevents UI thrash while typing.
- Show total result count in a subtle header: "1,247 packages" updated as search filters.
- Empty state (no results): SF Symbol `magnifyingglass` + "No packages match "xxx"" + "Try a different search term" subtext.
- Loading state (catalogue not yet loaded): `ProgressView("Loading catalogue…")` centered.
- Each row: `PackageRowView`. Tapping opens `PackageDetailView` as a sheet.
- Do NOT use `NavigationLink` for package detail — use `.sheet(item: $selectedPackage)`. This avoids polluting the navigation stack.

### 11.3 PackageDetailView (Sheet)

Sheet height: `.presentationDetents([.medium, .large])` with `.medium` as default.

Contents (top to bottom):
1. Icon (64×64) + name + kind badge — horizontally centered
2. One-line description
3. Divider
4. Version row: "Version" label + version string
5. Homepage row: "Homepage" label + clickable URL (opens in Safari)
6. Divider
7. Install / Uninstall button (full width)
8. "View on formulae.brew.sh" small link at bottom

### 11.4 InstalledView

- On appear: fire `brew list --casks --versions` and `brew list --formula --versions`, parse output into `[Package]`.
- Show two sections: "Apps" (casks) and "Tools" (formulae), or merge if one section is empty.
- Empty state: "Nothing installed yet." with a "Go to Explore" button that switches the tab.
- Swipe-to-delete gesture on each row triggers uninstall with a confirmation alert.
- Uninstall confirmation: `Alert` with title "Uninstall [Name]?" message "This will run brew uninstall [token]." buttons: "Uninstall" (destructive) and "Cancel".

### 11.5 UpdatesView

- On appear: run `brew outdated --json` and parse the JSON response.
- Show count in the sidebar badge (stored in `AppState`).
- Empty state (all up to date): SF Symbol `checkmark.seal.fill` (green) + "Everything is up to date."
- "Update All" button in the toolbar (`.toolbar` placement `.primaryAction`).
- Each row shows: icon, name, `1.2.3 → 1.3.0` version transition, individual "Update" button.

---

## 12. Console Drawer

The console drawer is a bottom-anchored panel inside the main window. It is **not a sheet, popover, or separate window.**

### Implementation

Use a `VStack` at the root of the detail content area:

```
VStack(spacing: 0) {
    // Main content (Explore / Installed / Updates)
    selectedView
        .frame(maxWidth: .infinity, maxHeight: .infinity)

    // Divider + resize handle
    if consoleOpen {
        ConsoleDrawer()
            .frame(height: consoleHeight)  // user-resizable
    }
}
```

### ConsoleDrawer internals

```
VStack(spacing: 0) {
    // Resize handle
    Rectangle()
        .frame(height: 4)
        .foregroundStyle(.separator)
        .gesture(DragGesture()...)

    // Toolbar
    HStack {
        Label("Console", systemImage: "terminal")
            .font(.caption.weight(.medium))
        Spacer()
        Button("Clear") { ... }
            .font(.caption)
        Button(action: toggleConsole) {
            Image(systemName: "xmark")
        }
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 6)

    Divider()

    // Log output
    ScrollViewReader { proxy in
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(consoleLog) { entry in
                    ConsoleLineView(entry: entry)
                }
            }
            .padding(8)
        }
    }
}
```

### Console line format

```
[HH:mm:ss] [brew install visual-studio-code] ==> Downloading...
```

- Timestamp: `.secondary` color
- Command: `.secondary` color, italic
- Output text: `.primary` color
- Error lines (stderr): tinted `.red`

### Auto-scroll behavior

- If the user is scrolled to (or near) the bottom, auto-scroll on new output.
- If the user has scrolled up (reading previous output), do NOT auto-scroll. Show a "↓ Jump to latest" floating button.

---

## 13. Onboarding Flow

### Screen 1: Welcome

Shown only if `!UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")`.

Full-screen view, centered content, max width 480pt.

Content:
- OpenBrew app icon (128×128)
- Headline: "Welcome to OpenBrew"
- Subheadline: "A native Mac interface for Homebrew — the package manager for macOS."
- If Homebrew is detected: "Homebrew is already installed. You're all set." → primary button "Get Started" → sets flag, dismisses onboarding.
- If Homebrew is NOT detected: secondary explanatory text + primary button "Install Homebrew".

### Screen 2: Installing Homebrew

Triggered by "Install Homebrew" button.

Content:
- Headline: "Installing Homebrew"
- Subtext: "This will also install Xcode Command Line Tools if needed. This may take a few minutes."
- Inline console view (same style as the main console drawer, ~200pt tall) streaming the install script output.
- Progress spinner while running.
- On success: green checkmark + "Homebrew installed successfully." + "Get Started" button.
- On failure: red exclamation + error text from console + "Try Again" button + "Get Help" link to brew.sh.

### Never show onboarding again once completed.

---

## 14. Error Handling

### Principles
- Every error must be surfaced to the user. Silent failures are not acceptable.
- Error messages must be human-readable. Never show raw Swift error descriptions or stderr dumps to the user.
- The console drawer always shows the raw output. The UI shows a friendly summary.

### Error surface points

| Error | Where it appears | Message |
|-------|-----------------|---------|
| Catalogue fetch fails | Inline in ExploreView | "Couldn't load packages. Check your internet connection." + Retry button |
| Install fails | InstallButton state | "Installation failed. See console for details." |
| Uninstall fails | Alert | "Couldn't remove [Name]. See console for details." |
| brew not found | App-level | Trigger onboarding flow |
| brew outdated fails | Inline in UpdatesView | "Couldn't check for updates." + Retry button |
| Network timeout | Inline | "Request timed out. Check your connection." |

### Network requests
- Set `timeoutInterval: 30` on all `URLRequest` instances.
- Retry once automatically on timeout before surfacing error to user.

### Process failures
- A `Process` exit code != 0 should be treated as a failure.
- Append a clearly marked error line to the console: `[ERROR] brew exited with code 1`.

---

## 15. Performance Rules

These are non-negotiable. Violating them degrades the user experience in ways that are hard to fix later.

- **Never block the main thread.** All network calls, JSON parsing, and `Process` execution happen in background `Task`s. UI updates hop back via `@MainActor`.
- **Catalogue JSON must be parsed off main thread.** The combined payload is ~10MB. Parsing it on main thread causes a visible freeze.
- **Never call `brew info` for the entire catalogue at load time.** Only call it for packages that are currently visible or when a user opens a detail sheet.
- **Icon loading is always async and lazy.** Icons are loaded when rows scroll into view, not when the list loads. Use `task(id: package.token)` modifier on `PackageIconView`.
- **Debounce search input.** 200ms debounce on `searchText` changes. Filtering 7,000+ packages on every keystroke causes stutter.
- **Use `LazyVStack` in the console drawer.** The log can grow large. `LazyVStack` prevents rendering off-screen rows.
- **Cap the console log.** Keep at most 2,000 lines in memory. Drop the oldest when exceeded.
- **Cache aggressively.** Catalogue JSON, resolved icons, and installed-state lookups all live on disk. Cold launch should feel instant after first run.

---

## 16. Open Source Standards

### Repository setup (do on day 1, before any code)

- `LICENSE` — MIT license, copyright "OpenBrew Contributors"
- `README.md` — project description, screenshot, build instructions (Xcode 16+, macOS 15+), how to contribute
- `CONTRIBUTING.md` — code style, branch naming (`feature/`, `fix/`, `chore/`), PR checklist, no-external-dependencies rule
- `.gitignore` — Xcode template + `DerivedData/`, `*.xcuserstate`, `.DS_Store`, `*.xccheckout`
- `.github/ISSUE_TEMPLATE/` — bug report and feature request templates
- `.github/PULL_REQUEST_TEMPLATE.md` — checklist: builds without warnings, tested on device, no new dependencies added

### CI — `.github/workflows/build.yml`

Trigger: `push` and `pull_request` on `main`.

Steps:
1. Checkout
2. `xcodebuild -scheme OpenBrew -destination 'platform=macOS' build`

Keep CI simple. No test runner in MVP — add it in v1.1.

### Code style

- SwiftUI views should be small and composable. If a view exceeds ~80 lines, split it.
- No force unwraps (`!`) outside of test code.
- No `print()` statements — use `OSLog` with a subsystem of `"com.openbrew.app"`.
- Mark all `@Observable` class mutations with `@MainActor` where they touch UI state.
- Every public function on a service class must have a one-line doc comment.
- File headers: no boilerplate copyright headers — they date quickly in open source. Just the filename as a comment if needed.

---

## 17. Testing Checklist

Before tagging v1.0, manually verify every item on this list on a real Mac (not just Simulator).

### Onboarding
- [ ] App correctly detects Homebrew absent on a clean Mac
- [ ] Homebrew install script streams output to onboarding console
- [ ] Success state transitions to main app correctly
- [ ] Onboarding does not show again after completion

### Explore
- [ ] Catalogue loads within 3 seconds on first launch (network)
- [ ] Catalogue loads within 0.5 seconds on second launch (cache)
- [ ] Search filters correctly for cask names, formula names, and descriptions
- [ ] Detail sheet opens and closes correctly
- [ ] Install button correctly disables while installing
- [ ] Install button shows correct state after install completes
- [ ] Homepage link opens in default browser

### Installed
- [ ] Lists all installed casks and formulae correctly
- [ ] Uninstall removes the package and updates the list
- [ ] Uninstall confirmation alert appears before executing
- [ ] Empty state shows when nothing is installed

### Updates
- [ ] Sidebar badge shows correct outdated count
- [ ] "Update All" runs `brew upgrade` and clears the list on success
- [ ] Individual package update works correctly
- [ ] "Everything is up to date" empty state shows correctly

### Console Drawer
- [ ] Toggle button opens and closes the drawer
- [ ] `⌘⌥C` keyboard shortcut works
- [ ] Output from install, uninstall, and upgrade all appear
- [ ] Timestamps are correct
- [ ] Auto-scroll to bottom works when scrolled to bottom
- [ ] Auto-scroll stops when user scrolls up
- [ ] "Jump to latest" button appears when scrolled up
- [ ] Clear button clears the log
- [ ] Drawer height is resizable and respects min/max
- [ ] Drawer open/closed state persists between app launches

### Light & Dark Mode
- [ ] All views look correct in Light mode
- [ ] All views look correct in Dark mode
- [ ] No hardcoded colors visible in either mode

### Apple Silicon & Intel
- [ ] Resolves brew at `/opt/homebrew/bin/brew` on Apple Silicon
- [ ] Resolves brew at `/usr/local/bin/brew` on Intel (if testable)

---

## 18. Hard Rules — Never Break These

These are the decisions that have been explicitly made and must not be revisited without a discussion and a new architectural decision record.

1. **No external dependencies.** Zero SPM packages. Apple frameworks only.
2. **No Mac App Store distribution in MVP.** Sandboxing breaks `Foundation.Process`.
3. **Never run brew on the main thread.** Always in a background `Task`.
4. **Never replicate brew logic in Swift.** Shell out for everything. OpenBrew is a GUI, not a package manager.
5. **No sudo prompts.** If brew needs elevated permissions, let the system handle it. Never call `sudo` programmatically.
6. **No scraping homepage URLs for icons.** Too unreliable. SF Symbol fallback is acceptable.
7. **`BrewManager` is the only place `Foundation.Process` is called.** No one-off process calls in views or other services.
8. **All console output routes through AppState.consoleLog.** No view directly reads from a pipe.
9. **No decorative animations.** Every animation communicates state.
10. **Do not build Maintenance tab in v1.0.** Log it as a GitHub Issue and move on.

---

*Last updated: MVP planning phase — pre-development*  
*Maintained by: OpenBrew Contributors*
