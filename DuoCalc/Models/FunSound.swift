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
        FunSound(id: 3, name: "鸡你太美", line: "鸡你太美", file: "fun_03_jinitai"),
        FunSound(id: 4, name: "遥遥领先", line: "遥遥领先", file: "fun_04_meiyao"),
        FunSound(id: 5, name: "泰裤辣", line: "泰裤辣", file: "fun_05_taikula"),
        FunSound(id: 6, name: "不讲武德", line: "年轻人不讲武德", file: "fun_06_wude"),
        FunSound(id: 7, name: "小飞棍来咯", line: "小飞棍来咯", file: "fun_07_xiaofeigun"),
        FunSound(id: 9, name: "Are U OK", line: "Are U OK", file: "fun_09_areuok"),
        FunSound(id: 10, name: "马什么梅", line: "马什么梅啊", file: "fun_10_mamoushengmei"),
        FunSound(id: 11, name: "钵钵鸡", line: "一元一串的钵钵鸡", file: "fun_11_bobuji"),
        FunSound(id: 12, name: "恐龙扛狼", line: "恐龙扛狼扛狼扛", file: "fun_12_konglong"),
        FunSound(id: 13, name: "全体起立", line: "全体起立", file: "fun_13_qitiqili"),
        FunSound(id: 14, name: "你是来拉屎的吧", line: "你是来拉屎的吧", file: "fun_14_lashi"),
        FunSound(id: 15, name: "大爷你先凉快吧", line: "大爷你先凉快吧", file: "fun_15_daye"),
        FunSound(id: 16, name: "We Are 伐木累", line: "We are 伐木累", file: "fun_16_famulei"),
        FunSound(id: 17, name: "真走啊", line: "真走啊", file: "fun_17_zhenzoua"),
        FunSound(id: 18, name: "我对钱没有兴趣", line: "我对钱没有兴趣", file: "fun_18_qian"),
        FunSound(id: 19, name: "哎呦不错哦", line: "哎呦不错哦", file: "fun_19_aiyou"),
        FunSound(id: 20, name: "公主请上车", line: "公主请上车", file: "fun_20_gongzhu"),
        FunSound(id: 21, name: "高价回收旧拖拉机", line: "高价回收旧拖拉机", file: "fun_21_tuolaji"),
        FunSound(id: 22, name: "是不是屌爆了", line: "是不是屌爆了", file: "fun_22_diaobaole"),
        FunSound(id: 23, name: "我们继续领先", line: "我们继续领先", file: "fun_23_jiqinglingxian")
    ]

    static func sound(id: Int) -> FunSound? {
        all.first { $0.id == id }
    }
}
