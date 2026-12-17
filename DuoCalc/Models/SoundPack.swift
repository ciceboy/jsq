import Foundation

struct VoiceCue {
    let token: String
    let text: String
}

enum SoundPack: String, CaseIterable, Identifiable {
    case drop
    case mechanical
    case bubble
    case woodfish
    case piano
    case musicbox
    case glass
    case sand
    case pixel
    case pulse
    case voice
    case off

    var id: String { rawValue }

    var name: String {
        switch self {
        case .drop: return "水滴"
        case .mechanical: return "机械键"
        case .bubble: return "气泡"
        case .woodfish: return "木鱼"
        case .piano: return "琴键"
        case .musicbox: return "八音盒"
        case .glass: return "玻璃"
        case .sand: return "沙沙"
        case .pixel: return "像素"
        case .pulse: return "脉冲"
        case .voice: return "真人女声"
        case .off: return "关闭"
        }
    }

    var detail: String {
        switch self {
        case .drop: return "正弦上滑音，清亮"
        case .mechanical: return "方波加短噪声，咔哒"
        case .bubble: return "圆润上滑音，柔和"
        case .woodfish: return "低频阻尼，木质闷响"
        case .piano: return "三角波泛音，尾音衰减"
        case .musicbox: return "高频泛音，清脆"
        case .glass: return "高频拍频，碰杯感"
        case .sand: return "滤波噪声，纸页感"
        case .pixel: return "两段方波，8-bit"
        case .pulse: return "低通方波，电子感"
        case .voice: return "系统中文女声朗读按键"
        case .off: return "不播放音效"
        }
    }

    static var all: [SoundPack] { SoundPack.allCases }
}

/// 设置页里的预览与模型共用同一套声音播放逻辑。
struct SoundPreview {
    static let digitCue = VoiceCue(token: "5", text: "五")
}
