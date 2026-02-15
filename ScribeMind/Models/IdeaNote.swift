import Foundation
import SwiftData

@Model
final class IdeaNote {
    var id: UUID
    var content: String
    var aiFeedback: String?
    var createdAt: Date
    var project: BookProject?

    init(content: String) {
        self.id = UUID()
        self.content = content
        self.aiFeedback = nil
        self.createdAt = Date()
        self.project = nil
    }
}
