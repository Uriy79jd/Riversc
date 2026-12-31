import SwiftUI
import UIKit

@main
struct TillApp: App {
    @State private var counter = Counter()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            CountScreen()
                .environment(counter)
                .preferredColorScheme(.light)
                .onChange(of: phase, initial: true) { _, now in
                    // Don't let the phone lock in the middle of a count.
                    UIApplication.shared.isIdleTimerDisabled = now == .active
                }
        }
    }
}
