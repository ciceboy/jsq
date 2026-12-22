import XCTest
@testable import DuoCalc

final class CalculatorModelTests: XCTestCase {
    private var settings: SettingsStore!
    private var model: CalculatorModel!
    private var historyKey: String!
    private var savedSettings: (sound: String, haptics: Bool, fun: Bool, decimals: Int)!

    override func setUp() {
        super.setUp()
        settings = SettingsStore()
        savedSettings = (settings.soundID, settings.hapticsEnabled,
                         settings.funSoundEnabled, settings.decimals)
        settings.soundID = "off"
        settings.hapticsEnabled = false
        settings.funSoundEnabled = false
        settings.decimals = 6
        historyKey = "duocalc.tests.\(UUID().uuidString)"
        model = CalculatorModel(settings: settings, historyKey: historyKey)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: historyKey)
        settings.soundID = savedSettings.sound
        settings.hapticsEnabled = savedSettings.haptics
        settings.funSoundEnabled = savedSettings.fun
        settings.decimals = savedSettings.decimals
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

    /// 钢琴音阶键位映射：低音 sol → sol′ 连续上行，右侧 4 键及功能键静音。
    func testScaleNoteMapping() {
        let expected: [CalcKey: String] = [
            .openParen: "scale_g3", .closeParen: "scale_g3",
            .digit("0"): "scale_a3", .dot: "scale_b3",
            .digit("1"): "scale_c4", .digit("2"): "scale_d4", .digit("3"): "scale_e4",
            .digit("4"): "scale_f4", .digit("5"): "scale_g4", .digit("6"): "scale_a4",
            .digit("7"): "scale_b4", .digit("8"): "scale_c5", .digit("9"): "scale_d5",
            .clear: "scale_e5", .divide: "scale_f5", .multiply: "scale_g5"
        ]
        for (key, note) in expected {
            XCTAssertEqual(AudioService.scaleNote(for: key), note, "键位 \(key) 音符不符")
            XCTAssertNotNil(Bundle.main.url(forResource: note, withExtension: "wav"), "缺少 \(note).wav")
        }
        for silent in [CalcKey.backspace, .subtract, .add, .equals,
                       .sign, .percent, .insert("sin("), .memoryClear] {
            XCTAssertNil(AudioService.scaleNote(for: silent), "键位 \(silent) 应静音")
        }
    }

    /// 钢琴音阶与搞笑语音互斥，双向切换都会自动关闭另一方。
    func testScaleAndFunSoundMutualExclusion() {
        settings.funSoundEnabled = true
        settings.soundID = SoundPack.scale.id
        XCTAssertFalse(settings.funSoundEnabled, "选音阶应自动关闭搞笑语音")

        settings.funSoundEnabled = true
        XCTAssertEqual(settings.soundID, SoundPack.drop.id, "开搞笑应自动切回水滴")
    }
}
