import SwiftUI
import SwiftData

@main
struct ScribeMindApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [BookProject.self, IdeaNote.self])
    }
}
