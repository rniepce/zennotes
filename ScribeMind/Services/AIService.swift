import Foundation

enum AIServiceError: LocalizedError {
    case missingAPIKey
    case emptyContent
    case invalidURL
    case serverError(statusCode: Int, message: String)
    case decodingError(String)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Chave da API não configurada. Vá em Configurações e insira sua API Key."
        case .emptyContent:
            return "O conteúdo da ideia está vazio."
        case .invalidURL:
            return "URL da API inválida."
        case .serverError(let code, let message):
            return "Erro do servidor (\(code)): \(message)"
        case .decodingError(let detail):
            return "Erro ao interpretar resposta da IA: \(detail)"
        case .networkError(let error):
            return "Erro de rede: \(error.localizedDescription)"
        }
    }
}

final class AIService {
    private let endpoint = "https://api.openai.com/v1/chat/completions"

    // MARK: - Public API

    func analyzeIdea(
        content: String,
        projects: [BookProject],
        apiKey: String,
        model: String
    ) async throws -> AIResponse {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIServiceError.missingAPIKey
        }
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIServiceError.emptyContent
        }
        guard let url = URL(string: endpoint) else {
            throw AIServiceError.invalidURL
        }

        let systemPrompt = buildSystemPrompt(content: content, projects: projects)

        // Build request body
        let requestBody: [String: Any] = [
            "model": model,
            "temperature": 0.7,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": content]
            ]
        ]

        let jsonData = try JSONSerialization.data(withJSONObject: requestBody)

        // Configure URLRequest
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = jsonData
        request.timeoutInterval = 60

        // Execute request
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw AIServiceError.networkError(error)
        }

        // Validate HTTP status
        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            let body = String(data: data, encoding: .utf8) ?? "No response body"
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: body)
        }

        // Parse OpenAI response → extract the assistant message content
        let aiResponse = try extractAIResponse(from: data)
        return aiResponse
    }

    // MARK: - System Prompt Builder

    private func buildSystemPrompt(content: String, projects: [BookProject]) -> String {
        var projectsBlock = ""
        for project in projects {
            projectsBlock += """
            ID do Projeto: \(project.id.uuidString)
            Título: \(project.title)
            Mapa Narrativo: \(project.narrativeMap)
            ---
            
            """
        }

        return """
        Você é um editor literário brilhante auxiliando um autor.
        Aqui estão os projetos de livros atuais do autor:

        <projetos>
        \(projectsBlock)</projetos>

        A nova ideia capturada pelo autor é: "\(content)"

        Sua tarefa:
        1. Faça um comentário crítico, construtivo e breve (máximo 3 parágrafos) sobre a ideia.
        2. Identifique qual projeto acima é o melhor "lar" narrativo para a ideia.

        Você DEVE responder ESTRITAMENTE em formato JSON com a seguinte estrutura (não use marcação markdown ```json em volta da resposta, retorne apenas o objeto puro):
        {
          "comentario": "Seu feedback editorial aqui",
          "id_do_livro_sugerido": "O UUID do projeto escolhido em formato string, ou null se não encaixar em nenhum"
        }
        """
    }

    // MARK: - Response Extraction

    private func extractAIResponse(from data: Data) throws -> AIResponse {
        // Parse the top-level OpenAI response
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let contentString = message["content"] as? String else {
            throw AIServiceError.decodingError("Formato de resposta da OpenAI inesperado.")
        }

        // The content itself is the JSON we asked for
        let trimmed = contentString.trimmingCharacters(in: .whitespacesAndNewlines)

        // Handle case where the model wraps in ```json ... ```
        let cleanedJSON: String
        if trimmed.hasPrefix("```") {
            let lines = trimmed.components(separatedBy: "\n")
            let filtered = lines.filter { !$0.hasPrefix("```") }
            cleanedJSON = filtered.joined(separator: "\n")
        } else {
            cleanedJSON = trimmed
        }

        guard let jsonData = cleanedJSON.data(using: .utf8) else {
            throw AIServiceError.decodingError("Não foi possível converter a resposta para dados.")
        }

        do {
            let aiResponse = try JSONDecoder().decode(AIResponse.self, from: jsonData)
            return aiResponse
        } catch {
            throw AIServiceError.decodingError(error.localizedDescription)
        }
    }
}
