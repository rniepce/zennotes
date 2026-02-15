import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    @Bindable var project: BookProject
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Form {
            Section("Título") {
                TextField("Título do livro", text: $project.title)
                    .font(.headline)
            }

            Section("Mapa Narrativo") {
                TextEditor(text: $project.narrativeMap)
                    .frame(minHeight: 200)
            }

            Section("Notas Vinculadas (\(project.notes.count))") {
                if project.notes.isEmpty {
                    Text("Nenhuma nota vinculada a este projeto.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(sortedNotes) { note in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.content)
                                .font(.body)
                                .lineLimit(3)

                            if let feedback = note.aiFeedback {
                                Text("🤖 \(feedback)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Text(note.createdAt, style: .date)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: unlinkNotes)
                }
            }
        }
        .navigationTitle(project.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sortedNotes: [IdeaNote] {
        project.notes.sorted { $0.createdAt > $1.createdAt }
    }

    private func unlinkNotes(at offsets: IndexSet) {
        let sorted = sortedNotes
        for index in offsets {
            sorted[index].project = nil
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: BookProject.self, IdeaNote.self, configurations: config)

    let project = BookProject(title: "O Último Farol", narrativeMap: "Um faroleiro solitário descobre mensagens em garrafas de um universo paralelo...")
    container.mainContext.insert(project)

    let note = IdeaNote(content: "E se o faroleiro encontrasse uma garrafa com sua própria letra?")
    note.project = project
    container.mainContext.insert(note)

    return NavigationStack {
        ProjectDetailView(project: project)
    }
    .modelContainer(container)
}
