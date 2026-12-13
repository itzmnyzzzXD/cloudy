import SwiftUI

@main
struct CloudyApp: App {
    @StateObject private var settings = CloudySettings()

    var body: some Scene {
        WindowGroup {
            CloudyHomeView()
                .environmentObject(settings)
                .preferredColorScheme(.dark)
        }
    }
}
