import SwiftUI
import SwiftData

struct ProjectsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BookProject.createdAt, order: .reverse) private var projects: [BookProject]
    @State private var showingAddProject = false

    var body: some View {
        NavigationStack {
            Group {
                if projects.isEmpty {
                    ContentUnavailableView(
                        "Nenhum Projeto",
                        systemImage: "book.closed.fill",
                        description: Text("Toque no botão + para criar seu primeiro projeto de livro.")
                    )
                } else {
                    List {
                        ForEach(projects) { project in
                            NavigationLink(destination: ProjectDetailView(project: project)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(project.title)
                                        .font(.headline)
                                    Text(project.narrativeMap)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                    HStack {
                                        Image(systemName: "note.text")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Text("\(project.notes.count) nota(s)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .onDelete(perform: deleteProjects)
                    }
                }
            }
            .navigationTitle("Projetos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddProject = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddProject) {
                AddProjectView()
            }
        }
    }

    private func deleteProjects(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(projects[index])
        }
    }
}

#Preview {
    ProjectsListView()
        .modelContainer(for: [BookProject.self, IdeaNote.self], inMemory: true)
}
