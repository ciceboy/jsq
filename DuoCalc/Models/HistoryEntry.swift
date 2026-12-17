import Foundation

struct HistoryEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var expression: String
    var result: String
    var note: String?
    var date: Date = Date()

    var lineText: String { "\(expression)=\(result)" }

    var copyText: String {
        if let note, !note.isEmpty {
            return "\(lineText) \(note)"
        }
        return lineText
    }
}
