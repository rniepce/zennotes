import Foundation
import SwiftData

@Model
final class BookProject {
    var id: UUID
    var title: String
    var narrativeMap: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \IdeaNote.project)
    var notes: [IdeaNote]

    init(title: String, narrativeMap: String) {
        self.id = UUID()
        self.title = title
        self.narrativeMap = narrativeMap
        self.createdAt = Date()
        self.notes = []
    }
}
