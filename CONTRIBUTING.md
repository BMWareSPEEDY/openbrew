# Contributing to OpenBrew

First off, thank you for considering contributing to OpenBrew! It's people like you that make OpenBrew a great tool for the macOS community.

## 🚀 How Can I Help?

### Reporting Bugs
- Check the [Issues](https://github.com/yourusername/OpenBrew/issues) to see if the bug has already been reported.
- If not, create a new issue. Include steps to reproduce, what you expected to see, and what actually happened.

### Suggesting Enhancements
- We love new ideas! Please open an issue to discuss your proposal before starting the implementation.

### Pull Requests
1. Fork the repo and create your branch from `main`.
2. Ensure your code follows the existing style (we use SwiftLint).
3. If you've added code that should be tested, add unit tests.
4. Update the documentation if necessary.
5. Submit your PR!

## 🛠️ Development Setup

1. Open `OpenBrew.xcodeproj`.
2. Ensure you have the latest stable version of Xcode.
3. The project uses the **Observation** framework and **Swift 6 Concurrency**, so familiarity with these is recommended.

## 📜 Coding Style

- **Strict Concurrency**: All new code must be compliant with Swift 6 strict concurrency checks.
- **UI Architecture**: We follow an `@Observable` AppState-driven architecture. Avoid local `@State` for data that should be globally synced.
- **Design**: Stick to the "Crystal" design theme established in `AppTheme.swift`.

## ⚖️ License
By contributing, you agree that your contributions will be licensed under its [MIT License](LICENSE).
