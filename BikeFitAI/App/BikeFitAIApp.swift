import SwiftUI
import SwiftData

@main
struct BikeFitAIApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [RiderProfile.self, Bike.self, FitSession.self])
    }
}
