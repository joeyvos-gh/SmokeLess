# Build- en teststatus

- Native Xcode-project (`.xcodeproj`)
- Swift / SwiftUI
- Deployment target: iOS 15.0
- Lokale opslag: UserDefaults + Codable
- Meldingen: UserNotifications
- Geen externe dependencies of verplichte accounts
- GitHub Actions: macOS 15, unsigned iOS-build en IPA-packaging

In deze omgeving is geen Xcode/iOS SDK aanwezig. Daarom is hier geen echte `xcodebuild`-run of simulator-/device-test uitgevoerd. De eerste GitHub Actions-run voert de compilercontrole uit. De workflow bewaart de volledige buildlog als Actions-artifact.
