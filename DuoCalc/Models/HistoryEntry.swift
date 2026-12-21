import Foundation

struct HistoryEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var expression: String
    var result: String
    /// 未经显示格式化截断的原始结果；旧版本历史没有此字段，解码为 nil。
    var value: Double?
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
