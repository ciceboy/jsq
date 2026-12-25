import XCTest
@testable import DuoCalc

final class CalculatorModelTests: XCTestCase {
    private var settings: SettingsStore!
    private var model: CalculatorModel!
    private var historyKey: String!
    private var savedSettings: (sound: String, haptics: Bool, decimals: Int, volume: Float)!

    override func setUp() {
        super.setUp()
        settings = SettingsStore()
        savedSettings = (settings.soundID, settings.hapticsEnabled, settings.decimals, settings.soundVolume)
        settings.soundID = "off"
        settings.hapticsEnabled = false
        settings.decimals = 6
        historyKey = "duocalc.tests.\(UUID().uuidString)"
        model = CalculatorModel(settings: settings, historyKey: historyKey)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: historyKey)
        settings.soundID = savedSettings.sound
        settings.hapticsEnabled = savedSettings.haptics
        settings.decimals = savedSettings.decimals
        settings.soundVolume = savedSettings.volume
        model = nil
        settings = nil
        super.tearDown()
    }

    private func press(_ keys: [CalcKey]) {
        keys.forEach { model.press($0) }
    }

    /// 核心精度回归：1÷3 显示 0.333333，但继续 ×3 必须得到 1，而不是 0.999999。
    func testContinuedCalculationKeepsFullPrecision() {
        press([.digit("1"), .divide, .digit("3"), .equals])
        XCTAssertEqual(model.displayText, "0.333333")
        press([.multiply, .digit("3"), .equals])
        XCTAssertEqual(model.displayText, "1")
        XCTAssertEqual(model.history.last?.value ?? 0, 1, accuracy: 1e-15)
    }

    /// 大数结果显示为科学计数法后继续运算，不能把 E 误读为自然常数 e。
    func testScientificNotationResultContinuesCorrectly() {
        for digit in "1234567890123456" {
            model.press(.digit(String(digit)))
        }
        model.press(.equals)
        XCTAssertTrue(model.displayText.contains("E"), model.displayText)
        XCTAssertFalse(model.displayText.contains("e"), model.displayText)
        press([.multiply, .digit("2"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0,
                       2_469_135_780_246_912, accuracy: 1)
    }

    func testFormatUsesUppercaseE() {
        XCTAssertEqual(model.format(1e15), "1E+15")
    }

    /// 历史求和用原始数值：两条 1÷3 求和后再 ×3 应得到 2。
    func testHistorySumUsesRawValues() {
        press([.digit("1"), .divide, .digit("3"), .equals])
        press([.digit("1"), .divide, .digit("3"), .equals])
        model.sumAll()
        XCTAssertEqual(model.displayText, "0.666667")
        press([.multiply, .digit("3"), .equals])
        XCTAssertEqual(model.displayText, "2")
    }

    /// 记忆召回保留原始精度：存入 1÷3，召回后 ×3 应得到 1。
    func testMemoryRecallKeepsFullPrecision() {
        press([.digit("1"), .divide, .digit("3"), .equals, .memoryAdd, .clear])
        press([.memoryRecall])
        XCTAssertEqual(model.displayText, "0.333333")
        press([.multiply, .digit("3"), .equals])
        XCTAssertEqual(model.displayText, "1")
    }

    /// 旧版本历史 JSON 没有 value 字段，必须仍能解码。
    func testLegacyHistoryDecodesWithoutValue() throws {
        let json = """
        [{"id":"\(UUID().uuidString)","expression":"1÷3","result":"0.333333","date":0}]
        """
        let entries = try JSONDecoder().decode([HistoryEntry].self, from: Data(json.utf8))
        XCTAssertEqual(entries.count, 1)
        XCTAssertNil(entries.first?.value)
        XCTAssertEqual(entries.first?.result, "0.333333")
    }

    /// 函数括号里可以输入复合算式：sin(30+60) 应为 1，而不是 sin(30)+60。
    func testCompoundFunctionArgument() {
        press([.insert("sin("), .digit("3"), .digit("0"), .add,
               .digit("6"), .digit("0"), .equals])
        XCTAssertEqual(model.displayText, "1")
    }

    func testCompoundRadicand() {
        press([.insert("√("), .digit("9"), .add, .digit("1"), .digit("6"), .equals])
        XCTAssertEqual(model.displayText, "5")
    }

    /// eˣ 后输入的整个指数都属于幂：e^(2+3)，不是 e^2+3。
    func testExponentialKeyOpensParenthesizedExponent() {
        press([.insert("e^"), .digit("2"), .add, .digit("3"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0,
                       pow(2.718281828459045, 5), accuracy: 1e-9)
    }

    /// 已有操作数时按 10^ / e^ 是乘上指数因子：2 10^ 3 = 2000，不能把 2 吞进指数。
    func testExponentKeysMultiplyAfterOperand() {
        press([.digit("2"), .insert("10^"), .digit("3"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0, 2000, accuracy: 1e-9)
        press([.clear, .digit("5"), .insert("e^"), .digit("2"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0,
                       5 * pow(2.718281828459045, 2), accuracy: 1e-9)
        press([.clear, .digit("2"), .multiply, .insert("10^"), .subtract,
               .digit("3"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0, 0.002, accuracy: 1e-12)
        // = 之后按 e^ 仍应包裹结果：e^(5)
        press([.clear, .digit("5"), .equals, .insert("e^"), .equals])
        XCTAssertEqual(model.history.last?.value ?? 0,
                       pow(2.718281828459045, 5), accuracy: 1e-6)
    }

    /// EE 后指数没输完按 =：剥掉尾部孤立 E/E± 再算，不报错。
    func testTrailingIncompleteEETolerated() {
        press([.digit("1"), .insert("E"), .equals])
        XCTAssertEqual(model.history.last?.value ?? -1, 1, accuracy: 1e-12)
        press([.clear, .digit("1"), .insert("E"), .subtract, .equals])
        XCTAssertEqual(model.history.last?.value ?? -1, 1, accuracy: 1e-12)
        press([.clear, .digit("1"), .insert("E"), .subtract, .digit("3"), .equals])
        XCTAssertEqual(model.history.last?.value ?? -1, 0.001, accuracy: 1e-15)
    }

    /// × ÷ ^ 后按 − 输入负数：2×−3 = −6，2^−2 = 0.25。
    func testNegativeOperandAfterMultiplyAndPower() {
        press([.digit("2"), .multiply, .subtract, .digit("3"), .equals])
        XCTAssertEqual(model.displayText, "-6")
        press([.clear, .digit("2"), .insert("^"), .subtract, .digit("2"), .equals])
        XCTAssertEqual(model.displayText, "0.25")
    }

    /// EE 不能重复添加，指数里也不能再按小数点。
    func testRepeatedEEAndDotInExponentIgnored() {
        press([.digit("1"), .insert("E"), .insert("E"), .digit("2"),
               .insert("E"), .equals])
        XCTAssertEqual(model.displayText, "100")
        press([.clear, .digit("1"), .insert("E"), .subtract, .digit("3"),
               .dot, .equals])
        XCTAssertEqual(model.history.last?.value ?? 0, 0.001, accuracy: 1e-15)
    }

    /// ʸ√ 显示为数学写法：先输入的被开方数放在根号里，根指数显示为上标。
    func testYRootDisplayMathNotation() {
        press([.digit("2"), .digit("7"), .insert("ʸ√"), .digit("3")])
        XCTAssertEqual(model.displayText, "³√27")
        press([.equals])
        XCTAssertEqual(model.history.last?.value ?? 0, 3, accuracy: 1e-12)
        XCTAssertEqual(model.expressionText, "³√27")
        // 根指数尚未输入时显示占位符 ʸ
        press([.clear, .digit("1"), .digit("6"), .insert("ʸ√")])
        XCTAssertEqual(model.displayText, "ʸ√16")
        press([.digit("2")])
        XCTAssertEqual(model.displayText, "²√16")
        press([.equals])
        XCTAssertEqual(model.history.last?.value ?? 0, 4, accuracy: 1e-12)
        // 复合被开方数带括号放进根号
        press([.clear, .openParen, .subtract, .digit("8"), .closeParen,
               .insert("ʸ√"), .digit("3")])
        XCTAssertEqual(model.displayText, "³√(−8)")
        press([.equals])
        XCTAssertEqual(model.history.last?.value ?? 0, -2, accuracy: 1e-12)
    }

    func testHistoryStoresRawValue() {
        press([.digit("1"), .divide, .digit("3"), .equals])
        XCTAssertEqual(model.history.last?.result, "0.333333")
        XCTAssertEqual(model.history.last?.value ?? 0, 1.0 / 3.0, accuracy: 1e-15)
    }

    /// 音阶演奏键位映射：低音 sol → sol′ 连续上行，右侧 4 键及功能键静音。
    func testScaleNoteMapping() {
        let expected: [CalcKey: String] = [
            .openParen: "g3", .closeParen: "g3",
            .digit("0"): "a3", .dot: "b3",
            .digit("1"): "c4", .digit("2"): "d4", .digit("3"): "e4",
            .digit("4"): "f4", .digit("5"): "g4", .digit("6"): "a4",
            .digit("7"): "b4", .digit("8"): "c5", .digit("9"): "d5",
            .clear: "e5", .divide: "f5", .multiply: "g5"
        ]
        for (key, note) in expected {
            XCTAssertEqual(AudioService.scaleNote(for: key), note, "键位 \(key) 音符不符")
            // 固定音源：真实钢琴（Salamander / Yamaha C5）+ 中音区 + 延音
            let name = AudioService.scaleFileName(note: note)
            XCTAssertEqual(name, "scale_celesta_mid_\(note)_sus")
            XCTAssertNotNil(Bundle.main.url(forResource: name, withExtension: "wav"),
                            "缺少 \(name).wav")
        }
        for silent in [CalcKey.backspace, .subtract, .add, .equals,
                       .sign, .percent, .insert("sin("), .memoryClear] {
            XCTAssertNil(AudioService.scaleNote(for: silent), "键位 \(silent) 应静音")
        }
    }

    /// 搞笑语音并入主音效列表、紧跟钢琴音阶，且与钢琴音阶天然互斥；播放方式与所选语音可持久化。
    func testFunSoundInMainPack() {
        let ids = SoundPack.all.map(\.id)
        XCTAssertEqual(ids.firstIndex(of: "fun"), (ids.firstIndex(of: "scale") ?? -1) + 1,
                       "搞笑语音应紧跟钢琴音阶")
        XCTAssertEqual(SoundPack.fun.name, "搞笑语音")
        settings.soundID = SoundPack.fun.id
        XCTAssertEqual(settings.soundPack, .fun)
        settings.funSoundMode = FunSoundMode.independent.rawValue
        settings.funSoundIndex = 7
        let fresh = SettingsStore()
        XCTAssertEqual(fresh.soundPack, .fun)
        XCTAssertEqual(fresh.funSoundModeValue, .independent)
        XCTAssertEqual(fresh.funSoundIndex, 7)
        settings.soundID = SoundPack.scale.id
        XCTAssertEqual(settings.soundPack, .scale, "选钢琴音阶应自动互斥搞笑语音")
    }

    /// 旧版搞笑语音开关为开启时，升级后自动迁移到音效列表中的「搞笑语音」。
    func testLegacyFunSoundMigration() {
        let d = UserDefaults.standard
        let savedSound = d.string(forKey: "duocalc.soundID")
        let savedFun = d.object(forKey: "duocalc.funSoundEnabled")
        d.set(true, forKey: "duocalc.funSoundEnabled")
        d.set("drop", forKey: "duocalc.soundID")
        let fresh = SettingsStore()
        XCTAssertEqual(fresh.soundPack, .fun, "旧版开启的搞笑语音应迁移为新音效项")
        if let savedFun { d.set(savedFun, forKey: "duocalc.funSoundEnabled") } else {
            d.removeObject(forKey: "duocalc.funSoundEnabled")
        }
        if let savedSound { d.set(savedSound, forKey: "duocalc.soundID") } else {
            d.removeObject(forKey: "duocalc.soundID")
        }
    }

    /// 音效音量持久化并同步到 AudioService，范围限定在 0...1，默认 1.0。
    func testSoundVolumePersistenceAndSync() {
        let d = UserDefaults.standard
        d.removeObject(forKey: "duocalc.soundVolume")
        let fresh = SettingsStore()
        XCTAssertEqual(fresh.soundVolume, 1.0, "默认音量应为满格")
        XCTAssertEqual(AudioService.shared.soundVolume, 1.0)

        fresh.soundVolume = 0.35
        XCTAssertEqual(AudioService.shared.soundVolume, 0.35, "音量变化应即时同步到播放服务")
        let reloaded = SettingsStore()
        XCTAssertEqual(reloaded.soundVolume, 0.35, accuracy: 1e-6, "音量应持久化")

        fresh.soundVolume = 2.0
        XCTAssertEqual(fresh.soundVolume, 1.0, "音量上限应夹到 1")
        fresh.soundVolume = -1.0
        XCTAssertEqual(fresh.soundVolume, 0.0, "音量下限应夹到 0")
        XCTAssertEqual(AudioService.shared.soundVolume, 0.0)
    }
}
