import SwiftUI
import UIKit

final class CalculatorModel: ObservableObject {
    let settings: SettingsStore

    @Published var mode: CalcMode = .basic
    @Published var secondActive = false
    @Published var radians = false
    @Published var expressionText: String = ""
    @Published var displayText: String = "0"
    @Published var history: [HistoryEntry] = []

    @Published var showingSettings = false
    @Published var showDisplayMenu = false
    @Published var rowMenuTarget: HistoryEntry?
    @Published var selectedRowID: UUID?
    @Published var showClearConfirm = false
    @Published var showNotePrompt = false
    @Published var noteDraft = ""
    @Published var toast: String?

    private var expr: String = ""
    private var evaluatedExpression: String = ""
    private var justEvaluated = false
    private var errorState = false
    private var memory: Double = 0
    private var noteTargetID: UUID?
    private let historyKey: String
    /// 精确数值占位符（⟨n⟩）到原始 Double 的映射。表达式内部只存占位符，
    /// 显示时替换为格式化文本，避免 1÷3 这类结果被显示小数位截断后再运算。
    private var preciseValues: [String: Double] = [:]
    private var preciseCounter = 0
    /// 最近一次结算的原始结果，供按 = 后的大字显示格式化使用。
    private var lastResultValue: Double?

    init(settings: SettingsStore, historyKey: String = "duocalc.history.v1") {
        self.settings = settings
        self.historyKey = historyKey
        if let data = UserDefaults.standard.data(forKey: historyKey),
           let saved = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            // 旧版本历史按“最新在前”保存；统一迁移为时间正序（最新在最后）
            if let first = saved.first, let last = saved.last, first.date > last.date {
                history = saved.reversed()
            } else {
                history = saved
            }
        }
    }

    // MARK: - Key handling

    func press(_ key: CalcKey) {
        giveFeedback(for: key)

        switch key {
        case .digit(let d):
            inputDigit(d)
        case .dot:
            inputDot()
        case .add:
            inputOperator("+")
        case .subtract:
            inputOperator("−")
        case .multiply:
            inputOperator("×")
        case .divide:
            inputOperator("÷")
        case .equals:
            evaluate()
        case .clear:
            clearEntry()
        case .backspace:
            backspace()
        case .percent:
            appendPostfix("%")
        case .sign:
            toggleSign()
        case .openParen:
            inputParen("(")
        case .closeParen:
            inputParen(")")
        case .insert(let text):
            insertFunction(text)
        case .memoryClear:
            memory = 0
            showToast("已清除记忆")
        case .memoryAdd:
            if let value = currentValue() {
                memory += value
                showToast("已存入记忆")
            }
        case .memorySubtract:
            if let value = currentValue() {
                memory -= value
                showToast("已从记忆减去")
            }
        case .memoryRecall:
            if justEvaluated || errorState {
                expr = ""
                justEvaluated = false
                errorState = false
            }
            expr += preciseToken(for: memory)
        case .random:
            var s = String(format: "%.6f", Double.random(in: 0..<1))
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s += "0" }
            if justEvaluated || errorState {
                expr = ""
                justEvaluated = false
                errorState = false
            }
            expr += s
        case .toggleAngle:
            radians.toggle()
        case .second:
            secondActive.toggle()
        }

        refreshDisplay()
    }

    private func inputDigit(_ d: String) {
        if errorState || justEvaluated {
            expr = ""
            errorState = false
            justEvaluated = false
        }
        if expr == "0" {
            expr = d
        } else {
            expr += d
        }
    }

    private func inputDot() {
        if errorState || justEvaluated {
            expr = ""
            errorState = false
            justEvaluated = false
        }
        let suffix = trailingNumberSegment(of: expr)
        if suffix.contains(".") || suffix.contains("E") { return }
        if suffix.isEmpty {
            expr += "0."
        } else {
            expr += "."
        }
    }

    private func inputOperator(_ op: String) {
        if errorState { return }
        if justEvaluated { justEvaluated = false }
        // × ÷ ^ ʸ√ ( 后面按 − 是输入负数（如 2×−3），不是替换运算符。
        // 函数括号不自动闭合：sin(30+60) 里的 + 属于函数参数，
        // 显示层会补出右括号让作用范围可见，按 = 时统一补齐。
        if op == "−", let last = expr.last,
           "×÷^(".contains(last) || expr.hasSuffix("ʸ√") {
            expr += "−"
            return
        }
        if expr.isEmpty || expr == "−" {
            if op == "−" && expr.isEmpty {
                expr = "−"
                return
            }
            expr = "0"
        }
        while expr.count > 1, let last = expr.last, "+−×÷^".contains(last) {
            expr.removeLast()
        }
        expr += op
    }

    private func appendPostfix(_ text: String) {
        if errorState { clearEntry() }
        if justEvaluated { justEvaluated = false }
        if expr.isEmpty || expr == "−" { expr += "0" }
        expr = parenthesizedIfNegative(expr) + text
    }

    private func inputParen(_ paren: String) {
        if errorState { clearEntry() }
        if paren == "(" {
            if justEvaluated {
                justEvaluated = false
                expr = "("
                return
            }
            if endsWithOperand(expr) {
                expr += "×("
            } else {
                expr += "("
            }
            return
        }
        // ")"
        if justEvaluated { return }
        let opens = expr.filter { $0 == "(" }.count
        let closes = expr.filter { $0 == ")" }.count
        if opens > closes && endsWithOperand(expr) {
            expr += ")"
        }
    }

    private func insertFunction(_ text: String) {
        if errorState { clearEntry() }

        if text == "^" || text == "ʸ√" {
            if justEvaluated { justEvaluated = false }
            if expr.isEmpty || expr == "−" { expr += "0" }
            expr += text
            return
        }

        if text == "E" {
            if justEvaluated { justEvaluated = false }
            // 当前数字已经带 E 时不再重复添加，避免 1E2E3 这类非法写法
            if trailingNumberSegment(of: expr).contains("E") { return }
            // EE 前面不是数字时补 1，避免出现 2+E3 这类非法写法
            if expr.isEmpty || !(expr.last?.isASCIIDigit ?? false) {
                expr += "1"
            }
            expr += "E"
            return
        }

        let isConstant = (text == "π" || text == "e")
        let opensBlock = text.hasSuffix("(") || text == "e^" || text == "10^"

        if justEvaluated {
            if opensBlock && !expr.isEmpty {
                expr = wrapped(text, operand: expr)
            } else if !opensBlock && !isConstant {
                expr = parenthesizedIfNegative(expr) + text
            } else {
                expr += text
            }
            justEvaluated = false
            return
        }

        if opensBlock {
            if endsWithOperand(expr) {
                if text == "e^" || text == "10^" {
                    // 已有操作数时是乘上指数因子：2 10^ 3 = 2×10³，不能把 2 吞进指数
                    expr += "×" + text + "("
                } else {
                    expr = wrapped(text, operand: expr)
                }
            } else if text == "e^" || text == "10^" {
                // 带括号打开指数：e^(2+3) 而不是 e^2+3
                expr += text + "("
            } else {
                expr += text
            }
        } else if isConstant {
            // 常量不补 0，单独按 π 显示 π，与前面数字相邻时由求值器按隐式乘法处理
            expr += text
        } else {
            if expr.isEmpty || expr == "−" { expr += "0" }
            expr = parenthesizedIfNegative(expr) + text
        }
    }

    private func wrapped(_ opener: String, operand: String) -> String {
        if opener.hasSuffix("(") {
            return opener + operand + ")"
        }
        if opener == "e^" {
            return "e^(" + operand + ")"
        }
        if opener == "10^" {
            return "10^(" + operand + ")"
        }
        return opener + operand
    }

    private func toggleSign() {
        if errorState { clearEntry() }
        if justEvaluated {
            expr = "−(" + expr + ")"
            justEvaluated = false
            return
        }
        if expr.isEmpty || expr == "−" {
            expr = "−"
            return
        }
        var chars = Array(expr)
        let start = trailingOperandStart(chars)
        // 末尾是运算符时不做处理
        if start >= chars.count { return }
        if start > 0, chars[start - 1] == "−" {
            let prev: Character? = start > 1 ? chars[start - 2] : nil
            if prev == nil || "+−×÷^(".contains(prev!) {
                chars.remove(at: start - 1)
                expr = String(chars)
                return
            }
        }
        chars.insert("−", at: start)
        expr = String(chars)
    }

    /// 找到末尾操作数的起始位置（支持数字、括号、函数、π/e、后缀 ²³!%⁻¹）
    private func trailingOperandStart(_ chars: [Character]) -> Int {
        var idx = chars.count - 1
        var depth = 0
        var counting = false
        let postfixSet: [Character] = ["²", "³", "!", "%", "¹", "⁻", "π", "e", "√", "∛", "ʸ", "⟨", "⟩"]
        while idx >= 0 {
            let ch = chars[idx]
            if ch == ")" {
                depth += 1
                idx -= 1
                counting = true
                continue
            }
            if ch == "(" {
                if depth == 0 { break }
                depth -= 1
                idx -= 1
                counting = true
                continue
            }
            if depth > 0 {
                idx -= 1
                continue
            }
            if ch.isASCIIDigit || ch == "." || ch == "E" {
                idx -= 1
                counting = true
                continue
            }
            if postfixSet.contains(ch) {
                idx -= 1
                counting = true
                continue
            }
            if ch.isLetter && counting {
                idx -= 1
                continue
            }
            break
        }
        return idx + 1
    }

    /// 普通键盘的智能括号键：当前是否适合补一个右括号
    var canCloseParen: Bool {
        guard !justEvaluated, !errorState else { return false }
        let opens = expr.filter { $0 == "(" }.count
        let closes = expr.filter { $0 == ")" }.count
        return opens > closes && endsWithOperand(expr)
    }

    /// 单独的负数（如 −5、-5）加括号，避免 −5² 被算成 −25
    private func parenthesizedIfNegative(_ s: String) -> String {
        guard s.hasPrefix("−") || s.hasPrefix("-") else { return s }
        let rest = String(s.dropFirst())
        guard !rest.isEmpty else { return s }
        let t = rest.replacingOccurrences(of: "−", with: "-")
        let allowed = CharacterSet(charactersIn: "0123456789.E-+")
        guard t.rangeOfCharacter(from: allowed.inverted) == nil, Double(t) != nil else { return s }
        return "(\(s))"
    }

    private func backspace() {
        if errorState || justEvaluated {
            clearEntry()
            return
        }
        if expr.isEmpty { return }
        if expr.hasSuffix("⟩"),
           let open = expr.lastIndex(of: "⟨"),
           expr[expr.index(after: open)..<expr.index(before: expr.endIndex)]
               .allSatisfy({ $0.isASCIIDigit }) {
            expr.removeSubrange(open..<expr.endIndex)
            return
        }
        let suffixes = [
            "asinh(", "acosh(", "atanh(",
            "sinh(", "cosh(", "tanh(",
            "asin(", "acos(", "atan(",
            "sin(", "cos(", "tan(",
            "log(", "ln(", "√(", "∛(",
            "⁻¹", "ʸ√", "e^(", "10^(", "e^", "10^"
        ]
        for s in suffixes {
            if expr.hasSuffix(s) {
                expr.removeLast(s.count)
                return
            }
        }
        expr.removeLast()
    }

    private func evaluate() {
        if errorState {
            clearEntry()
            return
        }
        if justEvaluated { return }
        var raw = expr.trimmingCharacters(in: .whitespaces)
        if raw.isEmpty { return }
        // 末尾还是运算符（如 5+、1+2×）时按 =：删掉最后一个符号再计算，不报错
        while raw.count > 1, let last = raw.last, "+−×÷^".contains(last) {
            raw.removeLast()
        }
        if raw == "−" { raw = "0" }
        // 尾部孤立 E / E±（EE 后指数还没输完）：按 = 时去掉尾巴再算，1E → 1
        for suffix in ["E−", "E-", "E+", "E"] where raw.hasSuffix(suffix) {
            raw.removeLast(suffix.count)
            break
        }
        let balanced = balanceParens(raw)
        guard let value = Evaluator.evaluate(balanced, radians: radians,
                                             variables: preciseValues),
              value.isFinite else {
            errorState = true
            return
        }
        let result = format(value)
        let shownExpression = displayExpression(balanced)
        let entry = HistoryEntry(expression: shownExpression, result: result, value: value)
        history.append(entry)
        if history.count > 500 {
            history.removeFirst(history.count - 500)
        }
        saveHistory()
        evaluatedExpression = shownExpression
        lastResultValue = value
        expr = preciseToken(for: value)
        justEvaluated = true
    }

    private func clearEntry() {
        expr = ""
        lastResultValue = nil
        evaluatedExpression = ""
        justEvaluated = false
        errorState = false
        expressionText = ""
        displayText = "0"
    }

    private func refreshDisplay() {
        if errorState {
            expressionText = displayExpression(expr)
            displayText = "错误"
            return
        }
        if expr.isEmpty {
            expressionText = ""
            displayText = "0"
            return
        }
        if justEvaluated {
            // 按 = 之后：上方小字显示完整算式，大字显示结果
            expressionText = evaluatedExpression
            displayText = lastResultValue.map { format($0) }
                ?? displayExpression(expr).replacingOccurrences(of: "−", with: "-")
            return
        }
        // 输入过程中不结算：大字直接显示正在输入的完整算式
        // 只自动补齐函数键自带的括号（如 sin(90 → sin(90)），手动按的 ( 不显示右括号
        expressionText = ""
        displayText = displayExpression(balanceFunctionParens(expr))
    }

    // MARK: - Helpers

    private func endsWithOperand(_ s: String) -> Bool {
        guard let last = s.last else { return false }
        return last.isASCIIDigit || ".)πe!²³%¹⟩".contains(last)
    }

    /// 末尾正在输入的数字片段，包含 EE 记数的指数符号，如 "1E−3" 整体。
    private func trailingNumberSegment(of s: String) -> String {
        let chars = Array(s)
        var idx = chars.count - 1
        var result = ""
        while idx >= 0 {
            let ch = chars[idx]
            if ch.isASCIIDigit || ch == "." || ch == "E" {
                result.insert(ch, at: result.startIndex)
                idx -= 1
            } else if (ch == "−" || ch == "-"), idx > 0, chars[idx - 1] == "E" {
                result.insert(ch, at: result.startIndex)
                idx -= 1
            } else {
                break
            }
        }
        return result
    }

    private func isPlainNumber(_ s: String) -> Bool {
        if s.isEmpty { return false }
        let t = s.replacingOccurrences(of: "−", with: "-")
        let allowed = CharacterSet(charactersIn: "0123456789.E-")
        if t.rangeOfCharacter(from: allowed.inverted) != nil { return false }
        return Double(t) != nil
    }

    private func balanceParens(_ s: String) -> String {
        let opens = s.filter { $0 == "(" }.count
        let closes = s.filter { $0 == ")" }.count
        if opens > closes {
            return s + String(repeating: ")", count: opens - closes)
        }
        return s
    }

    /// 仅用于显示：只补齐函数键产生的未闭合括号，手动按的 ( 保持原样
    private func balanceFunctionParens(_ s: String) -> String {
        var stack: [Bool] = []
        let chars = Array(s)
        for (index, ch) in chars.enumerated() {
            if ch == "(" {
                let prev: Character? = index > 0 ? chars[index - 1] : nil
                let prevPrev: Character? = index > 1 ? chars[index - 2] : nil
                // e^( / 10^( 的括号也算函数键产生的
                let isExponent = prev == "^" && (prevPrev == "e" || prevPrev == "0")
                let isFn = isExponent
                    || (prev.map { $0.isLetter || $0 == "√" || $0 == "∛" } ?? false)
                stack.append(isFn)
            } else if ch == ")" {
                if !stack.isEmpty { stack.removeLast() }
            }
        }
        var out = s
        while let top = stack.last, top {
            out += ")"
            stack.removeLast()
        }
        return out
    }

    private func currentValue() -> Double? {
        if justEvaluated, let value = lastResultValue { return value }
        if expr.isEmpty { return 0 }
        return Evaluator.evaluate(balanceParens(expr), radians: radians,
                                  variables: preciseValues)
    }

    /// 为原始数值生成一个内部占位符并登记其精确值。
    private func preciseToken(for value: Double) -> String {
        // 只保留当前表达式仍引用的占位符，避免长期使用时无限累积。
        if preciseValues.count > 64 {
            preciseValues = preciseValues.filter { expr.contains($0.key) }
        }
        preciseCounter += 1
        let token = "⟨\(preciseCounter)⟩"
        preciseValues[token] = value
        return token
    }

    /// 把表达式里的精确数值占位符替换为格式化文本，仅用于显示与历史记录。
    private func displayExpression(_ s: String) -> String {
        var out = s
        for (token, value) in preciseValues where out.contains(token) {
            out = out.replacingOccurrences(of: token, with: format(value))
        }
        // xʸ√y 渲染成数学写法 ʸ√x（根指数上标、被开方数在根号里）
        return PrettyDisplay.yRoot(out)
    }

    func format(_ value: Double) -> String {
        if value.isNaN || value.isInfinite { return "错误" }
        if abs(value) < 1e-12 { return "0" }
        let k = min(max(settings.decimals, 0), 8)
        if abs(value) >= 1e15 || abs(value) < 1e-9 {
            let digits = min(max(k, 1), 8)
            return String(format: "%.\(digits)g", value).replacingOccurrences(of: "e", with: "E")
        }
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.numberStyle = .decimal
        f.usesGroupingSeparator = false
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = k
        f.roundingMode = .halfUp
        return f.string(from: NSNumber(value: value)) ?? String(value)
    }

    // MARK: - Feedback

    private func giveFeedback(for key: CalcKey) {
        let isDigit: Bool
        var style: UIImpactFeedbackGenerator.FeedbackStyle = .light

        switch key {
        case .digit, .dot:
            isDigit = true
        case .add, .subtract, .multiply, .divide:
            isDigit = false
            style = .medium
        case .equals:
            isDigit = false
            style = .heavy
        default:
            isDigit = false
        }

        if settings.hapticsEnabled {
            Haptics.impact(style)
        }

        if settings.soundPack == .scale {
            AudioService.shared.playScale(key: key,
                                          timbre: settings.scaleTimbre,
                                          octave: settings.scaleOctave,
                                          sustain: settings.scaleSustain)
            return
        }

        if settings.funSoundEnabled {
            switch settings.funSoundModeValue {
            case .random:
                AudioService.shared.playFunRandom()
                return
            case .independent:
                if let sound = FunSound.sound(id: settings.funSoundIndex) {
                    AudioService.shared.playFun(sound)
                } else {
                    AudioService.shared.playFunRandom()
                }
                return
            case .onEquals:
                if key == .equals {
                    AudioService.shared.playFunRandom()
                    return
                }
            }
        }

        AudioService.shared.play(packID: settings.soundID, isDigit: isDigit)
    }

    // MARK: - Mode & menu actions

    func setMode(_ newMode: CalcMode) {
        if newMode == mode { return }
        mode = newMode
        secondActive = false
    }

    func tapRow(_ entry: HistoryEntry) {
        selectedRowID = entry.id
        rowMenuTarget = entry
    }

    func dismissRowMenu() {
        rowMenuTarget = nil
        selectedRowID = nil
    }

    func sumAll() {
        // 优先用历史里保存的原始数值求和；旧历史没有原始值时才回退到显示字符串。
        let total = history.compactMap { $0.value ?? Double($0.result) }.reduce(0, +)
        lastResultValue = total
        expr = preciseToken(for: total)
        evaluatedExpression = ""
        justEvaluated = true
        errorState = false
        refreshDisplay()
        showToast("求和结果已填入显示区")
    }

    func copyRow(_ entry: HistoryEntry) {
        UIPasteboard.general.string = entry.copyText
        showToast("已复制该行")
    }

    func deleteRow(_ entry: HistoryEntry) {
        history.removeAll { $0.id == entry.id }
        saveHistory()
    }

    func requestClear() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.showClearConfirm = true
        }
    }

    func clearAll() {
        history.removeAll()
        saveHistory()
        clearEntry()
        secondActive = false
        showToast("已清空全部历史和当前结果")
    }

    func promptNote(for entry: HistoryEntry) {
        noteTargetID = entry.id
        noteDraft = entry.note ?? ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.showNotePrompt = true
        }
    }

    func commitNote() {
        defer {
            noteTargetID = nil
            noteDraft = ""
        }
        guard let id = noteTargetID else { return }
        let trimmed = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if let idx = history.firstIndex(where: { $0.id == id }) {
            history[idx].note = trimmed.isEmpty ? nil : trimmed
            saveHistory()
        }
    }

    func showToast(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if self.toast == message {
                self.toast = nil
            }
        }
    }

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }
}
