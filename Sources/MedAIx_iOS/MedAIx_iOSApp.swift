import SwiftUI

@main
struct MedAIx_iOSApp: App {
    init() {
        AppTypography.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootAppView()
        }
    }
}
