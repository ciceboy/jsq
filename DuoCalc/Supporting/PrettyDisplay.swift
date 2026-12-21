import Foundation

/// 显示层美化：把内部表达式里的 xʸ√y 渲染成数学写法——根指数转成上标放在 √ 左上角，
/// 被开方数放在根号里。例如 27ʸ√3 → ³√27、16ʸ√2 → ²√16。
/// 只影响显示；内部表达式与求值逻辑不变（历史复制、回填仍是可求值的原始写法）。
enum PrettyDisplay {
    private static let supMap: [Character: String] = [
        "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
        "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        "-": "⁻", "−": "⁻"
    ]

    /// 从右往左处理每个 ʸ√：右侧（后按的）先转换，避免替换后索引错位。
    static func yRoot(_ s: String) -> String {
        guard s.contains("ʸ√") else { return s }
        var chars = Array(s)
        var i = chars.count - 2
        while i >= 0 {
            if chars[i] == "ʸ" && i + 1 < chars.count && chars[i + 1] == "√" {
                transformAt(&chars, yRootIndex: i)
            }
            i -= 1
        }
        return String(chars)
    }

    /// 把 chars 中以 index 处的 ʸ√ 为核心的 Aʸ√B 段替换为 上标(B)√A
    private static func transformAt(_ chars: inout [Character], yRootIndex index: Int) {
        // 提取根指数 B（ʸ√ 之后的操作数）：仅支持纯数字段（0-9 . − E）。
        // 括号根指数或嵌套根式无法干净地上标化，保持原样不转换。
        var bEnd = index + 2
        var hasB = false
        while bEnd < chars.count {
            let c = chars[bEnd]
            if c.isASCIIDigit || c == "." || c == "−" || c == "-" || c == "E" {
                bEnd += 1
                hasB = true
            } else {
                break
            }
        }
        // 根指数位置是已转换的上标/根号（嵌套根式）或括号时无法干净地上标化，保持原样
        if !hasB, bEnd < chars.count,
           "⁰¹²³⁴⁵⁶⁷⁸⁹⁻√ʸ(".contains(chars[bEnd]) {
            return
        }
        // 提取被开方数 A（ʸ√ 之前的操作数）
        let aStart = operandStart(in: chars, before: index)
        guard aStart < index else { return }
        let aText = String(chars[aStart..<index])
        var bText = String(chars[(index + 2)..<bEnd])
        if !hasB {
            // 根指数还没输入：显示占位符 ʸ（输入后自动变成上标数字）
            bText = "ʸ"
        }
        let sup = bText.map { supMap[$0] ?? String($0) }.joined()
        let replacement = Array(sup + "√" + aText)
        chars.replaceSubrange(aStart..<bEnd, with: replacement)
    }

    /// 从 before 位置向前找操作数起点（数字、括号、常量、后缀、函数等）。
    /// 遇到根式字符时区分两种情况：独立的 √/∛ 是函数前缀，属于被开方数的一部分
    /// （如 √(9)ʸ√3 应显示 ³√√(9)）；而紧跟在 ʸ 后面的 √ 属于更外层的 ʸ√ 对
    /// （如嵌套 8ʸ√3ʸ√2），不能被吞进当前被开方数。
    private static func operandStart(in chars: [Character], before index: Int) -> Int {
        var idx = index - 1
        var depth = 0
        var counting = false
        let postfixSet: Set<Character> = ["²", "³", "!", "%", "¹", "⁻", "π", "e", "⟨", "⟩"]
        while idx >= 0 {
            let ch = chars[idx]
            if ch == "√" || ch == "ʸ" || ch == "∛" {
                if ch == "√", idx > 0, chars[idx - 1] == "ʸ" {
                    return idx + 1 // 属于外层 ʸ√ 对：切断，不并入
                }
                if ch == "ʸ" {
                    return idx + 1 // 孤立的 ʸ（异常输入）：切断
                }
                return idx // 独立的 √/∛ 函数前缀：并入被开方数
            }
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
            if ch.isASCIIDigit || ch == "." || ch == "E" || ch == "⟨" || ch == "⟩" {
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
}
