import SwiftUI
import SwiftData

struct AddProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var narrativeMap = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Título do Livro") {
                    TextField("Ex: O Último Farol", text: $title)
                }

                Section("Mapa Narrativo") {
                    TextEditor(text: $narrativeMap)
                        .frame(minHeight: 200)
                        .overlay(alignment: .topLeading) {
                            if narrativeMap.isEmpty {
                                Text("Descreva a premissa, universo, tom e personagens…")
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8)
                                    .padding(.leading, 4)
                                    .allowsHitTesting(false)
                            }
                        }
                }
            }
            .navigationTitle("Novo Projeto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        let project = BookProject(title: title, narrativeMap: narrativeMap)
                        modelContext.insert(project)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    AddProjectView()
        .modelContainer(for: [BookProject.self, IdeaNote.self], inMemory: true)
}
