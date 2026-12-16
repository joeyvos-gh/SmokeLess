import SwiftUI

@main
struct SmokeLessApp: App {
    @StateObject private var storage = Storage()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(storage).preferredColorScheme(nil)
        }
    }
}
