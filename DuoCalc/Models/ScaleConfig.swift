import Foundation

/// 音阶演奏音色：由参数化合成音源生成，20 套主题下均可用
enum ScaleTimbre: String, CaseIterable, Identifiable {
    case piano
    case xylophone
    case celesta
    case epiano
    case musicbox

    var id: String { rawValue }

    var name: String {
        switch self {
        case .piano: return "钢琴"
        case .xylophone: return "木琴"
        case .celesta: return "钢片琴"
        case .epiano: return "电钢琴"
        case .musicbox: return "八音盒"
        }
    }

    var detail: String {
        switch self {
        case .piano: return "明亮泛音，带击弦感"
        case .xylophone: return "木质短促，清脆利落"
        case .celesta: return "纯净金属感，长尾音"
        case .epiano: return "柔和圆润，带轻微颤音"
        case .musicbox: return "高频叮咚，晶莹剔透"
        }
    }

    static var all: [ScaleTimbre] { ScaleTimbre.allCases }

    static func timbre(id: String) -> ScaleTimbre {
        ScaleTimbre(rawValue: id) ?? .piano
    }
}

/// 音阶演奏音区：相对基准音高（G3~G5）的八度偏移
enum ScaleOctave: String, CaseIterable, Identifiable {
    case low
    case mid
    case high

    var id: String { rawValue }

    var name: String {
        switch self {
        case .low: return "低音区"
        case .mid: return "中音区"
        case .high: return "高音区"
        }
    }

    var detail: String {
        switch self {
        case .low: return "G3 ~ G5，厚重低沉"
        case .mid: return "G4 ~ G6，升一个八度"
        case .high: return "G5 ~ G7，明亮清亮"
        }
    }

    static var all: [ScaleOctave] { ScaleOctave.allCases }

    static func octave(id: String) -> ScaleOctave {
        ScaleOctave(rawValue: id) ?? .mid
    }
}
