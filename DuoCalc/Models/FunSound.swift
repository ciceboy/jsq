import Foundation

/// 搞笑语音的播放模式。
enum FunSoundMode: String, CaseIterable, Identifiable {
    /// 每次按键随机播放一条语音
    case random
    /// 从列表里选一条固定语音作为按键音
    case independent
    /// 按键保持普通音效，只在按 = 时播放一条随机语音
    case onEquals

    var id: String { rawValue }

    var name: String {
        switch self {
        case .random: return "随机播放"
        case .independent: return "独立选择"
        case .onEquals: return "按 = 播放"
        }
    }

    var detail: String {
        switch self {
        case .random: return "每次按键随机播放一条热梗语音"
        case .independent: return "从下方列表选一条语音作为按键音"
        case .onEquals: return "普通按键音效不变，按 = 出结果时播放"
        }
    }
}

/// 内置的搞笑语音条目（音频文件位于 Resources/Audio）。
struct FunSound: Identifiable, Equatable {
    let id: Int
    let name: String
    let line: String
    let file: String

    static let all: [FunSound] = [
        FunSound(id: 1, name: "你干嘛", line: "你干嘛~哎呦", file: "fun_01_niganma"),
        FunSound(id: 2, name: "友商", line: "友商是傻逼", file: "fun_02_youshang"),
        FunSound(id: 3, name: "鸡你太美", line: "鸡你太美", file: "fun_03_jinitai"),
        FunSound(id: 4, name: "遥遥领先", line: "遥遥领先", file: "fun_04_meiyao"),
        FunSound(id: 5, name: "泰裤辣", line: "泰裤辣", file: "fun_05_taikula"),
        FunSound(id: 6, name: "不讲武德", line: "年轻人不讲武德", file: "fun_06_wude"),
        FunSound(id: 7, name: "小飞棍来咯", line: "小飞棍来咯", file: "fun_07_xiaofeigun"),
        FunSound(id: 8, name: "干翻华为", line: "干翻华为", file: "fun_08_ganfanhua"),
        FunSound(id: 9, name: "Are U OK", line: "Are U OK", file: "fun_09_areuok"),
        FunSound(id: 10, name: "马什么梅", line: "马什么梅啊", file: "fun_10_mamoushengmei")
    ]

    static func sound(id: Int) -> FunSound? {
        all.first { $0.id == id }
    }
}
