import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            InboxView()
                .tabItem {
                    Label("Inbox", systemImage: "lightbulb.fill")
                }

            ProjectsListView()
                .tabItem {
                    Label("Projetos", systemImage: "books.vertical.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gearshape.fill")
                }
        }
    }
}

#Preview {
    ContentView()
}
