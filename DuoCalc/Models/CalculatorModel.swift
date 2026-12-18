import SwiftUI
import UIKit

final class CalculatorModel: ObservableObject {
    let settings: SettingsStore

    @Published var mode: CalcMode = .basic
    @Published var secondActive = false
    @Published var radians = true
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
    private let historyKey = "duocalc.history.v1"


    init(settings: SettingsStore) {
        self.settings = settings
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
            expr += format(memory)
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
        let suffix = trailingNumberSuffix(of: expr)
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
        expr += text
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

        if text == "^" || text == "E" || text == "ʸ√" {
            if justEvaluated { justEvaluated = false }
            if expr.isEmpty || expr == "−" { expr += "0" }
            expr += text
            return
        }

        let opensBlock = text.hasSuffix("(") || text == "e^" || text == "10^"

        if justEvaluated {
            if opensBlock && !expr.isEmpty {
                expr = wrapped(text, operand: expr)
            } else {
                expr += text
            }
            justEvaluated = false
            return
        }

        if opensBlock {
            if endsWithOperand(expr) {
                expr = wrapped(text, operand: expr)
            } else {
                expr += text
            }
        } else {
            if expr.isEmpty || expr == "−" { expr += "0" }
            expr += text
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
        var idx = chars.count - 1
        while idx >= 0, chars[idx].isNumber || chars[idx] == "." || chars[idx] == "E" {
            idx -= 1
        }
        // idx 指向数字段之前的字符（如果不是 − 则为运算符或括号）
        if idx >= 0, chars[idx] == "−" {
            let prev: Character? = idx > 0 ? chars[idx - 1] : nil
            if prev == nil || "+−×÷^(".contains(prev!) {
                chars.remove(at: idx)
                expr = String(chars)
                return
            }
        }
        // idx 指向的是数字段前一个字符，插入位置为 idx + 1
        let insertAt = idx + 1
        if insertAt <= chars.count {
            chars.insert("−", at: insertAt)
        }
        expr = String(chars)
    }

    private func backspace() {
        if errorState || justEvaluated {
            clearEntry()
            return
        }
        if expr.isEmpty { return }
        let suffixes = [
            "asinh(", "acosh(", "atanh(",
            "sinh(", "cosh(", "tanh(",
            "asin(", "acos(", "atan(",
            "sin(", "cos(", "tan(",
            "log(", "ln(", "√(", "∛(",
            "⁻¹", "ʸ√", "e^", "10^"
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
        let balanced = balanceParens(raw)
        guard let value = Evaluator.evaluate(balanced, radians: radians), value.isFinite else {
            errorState = true
            return
        }
        let result = format(value)
        let entry = HistoryEntry(expression: raw, result: result)
        history.append(entry)
        if history.count > 500 {
            history.removeFirst(history.count - 500)
        }
        saveHistory()
        evaluatedExpression = raw
        expr = result
        justEvaluated = true
    }

    private func clearEntry() {
        expr = ""
        evaluatedExpression = ""
        justEvaluated = false
        errorState = false
        expressionText = ""
        displayText = "0"
    }

    private func refreshDisplay() {
        if errorState {
            expressionText = expr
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
            displayText = expr.replacingOccurrences(of: "−", with: "-")
            return
        }
        // 输入过程中不结算：大字直接显示正在输入的完整算式
        expressionText = ""
        displayText = expr
    }

    // MARK: - Helpers

    private func endsWithOperand(_ s: String) -> Bool {
        guard let last = s.last else { return false }
        return last.isNumber || last == ")" || last == "π" || last == "e" || last == "!" || last == "²" || last == "³" || last == "%" || last == "¹"
    }

    private func trailingNumberSuffix(of s: String) -> String {
        var result = ""
        for ch in s.reversed() {
            if ch.isNumber || ch == "." || ch == "E" {
                result.insert(ch, at: result.startIndex)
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

    private func currentValue() -> Double? {
        if justEvaluated, let v = Double(displayText) { return v }
        if expr.isEmpty { return 0 }
        return Evaluator.evaluate(balanceParens(expr), radians: radians)
    }

    func format(_ value: Double) -> String {
        if value.isNaN || value.isInfinite { return "错误" }
        if abs(value) < 1e-12 { return "0" }
        let k = min(max(settings.decimals, 0), 8)
        if abs(value) >= 1e15 || abs(value) < 1e-9 {
            let digits = min(max(k, 1), 8)
            return String(format: "%.\(digits)g", value)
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
        let total = history.compactMap { Double($0.result) }.reduce(0, +)
        let sum = format(total)
        expr = sum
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
