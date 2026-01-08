import Foundation
import SQLiteData

@Table("words")
struct Word: Identifiable, Hashable {

    @Column(primaryKey: true)
    var id: UUID = UUID()

    var term = ""

    var translation = ""

    var sourceLanguage: Locale.Language

    var targetLanguage: Locale.Language

    var progress = 0.0

    var isLearning = true

    var createdAt: TimeInterval = Date().timeIntervalSince1970
    
    var updatedAt: TimeInterval = Date().timeIntervalSince1970

    var createdAtDate: Date {
        Date(timeIntervalSince1970: self.createdAt)
    }

    var updatedAtDate: Date {
        Date(timeIntervalSince1970: self.updatedAt)
    }

}
