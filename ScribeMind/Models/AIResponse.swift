import Foundation

struct AIResponse: Codable {
    let comentario: String
    let idDoLivroSugerido: String?

    enum CodingKeys: String, CodingKey {
        case comentario
        case idDoLivroSugerido = "id_do_livro_sugerido"
    }
}
