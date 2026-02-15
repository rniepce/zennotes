import SwiftUI
import SwiftData

struct InboxView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<IdeaNote> { $0.project == nil },
           sort: \IdeaNote.createdAt,
           order: .reverse)
    private var orphanNotes: [IdeaNote]

    @Query private var allProjects: [BookProject]

    @AppStorage("openai_api_key") private var apiKey = ""
    @AppStorage("openai_model") private var selectedModel = "gpt-4o-mini"

    @State private var newIdeaText = ""
    @State private var isAnalyzing = false
    @State private var showResultSheet = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""

    // AI result state
    @State private var currentNote: IdeaNote?
    @State private var aiComment = ""
    @State private var suggestedProject: BookProject?

    private let aiService = AIService()

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    // MARK: - Quick Capture Area
                    VStack(spacing: 12) {
                        Text("O que está na sua mente?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        TextEditor(text: $newIdeaText)
                            .frame(minHeight: 120, maxHeight: 160)
                            .padding(8)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(alignment: .topLeading) {
                                if newIdeaText.isEmpty {
                                    Text("Escreva sua ideia aqui…")
                                        .foregroundStyle(.tertiary)
                                        .padding(.top, 16)
                                        .padding(.leading, 12)
                                        .allowsHitTesting(false)
                                }
                            }

                        Button {
                            Task { await analyzeAndSave() }
                        } label: {
                            HStack {
                                if isAnalyzing {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "sparkles")
                                }
                                Text(isAnalyzing ? "Analisando…" : "Analisar com IA e Salvar")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.purple)
                        .disabled(
                            newIdeaText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            || isAnalyzing
                        )
                    }
                    .padding()

                    Divider()

                    // MARK: - Orphan Notes List
                    if orphanNotes.isEmpty {
                        ContentUnavailableView(
                            "Caixa de Entrada Vazia",
                            systemImage: "tray",
                            description: Text("Suas ideias soltas aparecerão aqui.")
                        )
                    } else {
                        List {
                            ForEach(orphanNotes) { note in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(note.content)
                                        .font(.body)
                                        .lineLimit(4)

                                    if let feedback = note.aiFeedback {
                                        HStack(alignment: .top, spacing: 4) {
                                            Image(systemName: "brain.head.profile")
                                                .font(.caption)
                                                .foregroundStyle(.purple)
                                            Text(feedback)
                                                .font(.caption)
                                                .foregroundStyle(.purple)
                                                .lineLimit(3)
                                        }
                                    }

                                    Text(note.createdAt, style: .relative)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 4)
                            }
                            .onDelete(perform: deleteNotes)
                        }
                        .listStyle(.plain)
                    }
                }

                // MARK: - Full-screen Loading Overlay
                if isAnalyzing {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.purple)
                        Text("A IA está analisando sua ideia…")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Cruzando com seus mapas narrativos")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .padding(32)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
            }
            .navigationTitle("Caixa de Entrada")
            .sheet(isPresented: $showResultSheet) {
                AIResultSheet(
                    comment: aiComment,
                    suggestedProject: suggestedProject,
                    onConfirm: confirmSuggestion,
                    onDismiss: { showResultSheet = false }
                )
            }
            .alert("Erro", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    // MARK: - AI Analysis Flow

    private func analyzeAndSave() async {
        let trimmed = newIdeaText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // 1. Save the note first
        let note = IdeaNote(content: trimmed)
        modelContext.insert(note)
        currentNote = note
        newIdeaText = ""

        // 2. Check API key
        guard !apiKey.isEmpty else {
            errorMessage = "Configure sua API Key da OpenAI em Configurações antes de analisar."
            showErrorAlert = true
            return
        }

        // 3. Call AI
        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let response = try await aiService.analyzeIdea(
                content: trimmed,
                projects: allProjects,
                apiKey: apiKey,
                model: selectedModel
            )

            // Store feedback on the note
            note.aiFeedback = response.comentario
            aiComment = response.comentario

            // Try to match the suggested project
            suggestedProject = nil
            if let suggestedID = response.idDoLivroSugerido,
               let uuid = UUID(uuidString: suggestedID) {
                suggestedProject = allProjects.first { $0.id == uuid }
            }

            showResultSheet = true

        } catch {
            errorMessage = error.localizedDescription
            showErrorAlert = true
        }
    }

    private func confirmSuggestion() {
        guard let note = currentNote, let project = suggestedProject else { return }
        note.project = project
        showResultSheet = false
    }

    private func deleteNotes(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(orphanNotes[index])
        }
    }
}

// MARK: - AI Result Sheet

struct AIResultSheet: View {
    let comment: String
    let suggestedProject: BookProject?
    let onConfirm: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // AI Feedback Section
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Feedback da IA", systemImage: "brain.head.profile")
                            .font(.headline)
                            .foregroundStyle(.purple)

                        Text(comment)
                            .font(.body)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    // Suggestion Section
                    if let project = suggestedProject {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Sugestão de Projeto", systemImage: "sparkles")
                                .font(.headline)
                                .foregroundStyle(.orange)

                            VStack(alignment: .leading, spacing: 6) {
                                Text(project.title)
                                    .font(.title3)
                                    .fontWeight(.bold)

                                Text(project.narrativeMap)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                            )

                            Button {
                                onConfirm()
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.right.circle.fill")
                                    Text("Mover para: \(project.title)")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                        }
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.secondary)
                            Text("A IA não identificou um projeto ideal para esta ideia. Ela permanecerá na Caixa de Entrada.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding()
            }
            .navigationTitle("Resultado da Análise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") {
                        onDismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    InboxView()
        .modelContainer(for: [BookProject.self, IdeaNote.self], inMemory: true)
}
