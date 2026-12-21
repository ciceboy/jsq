import Foundation

extension Character {
    /// 只认 ASCII 数字 0–9；Swift 的 isNumber 会把 ² ³ ¹ 也算作数字
    var isASCIIDigit: Bool { self >= "0" && self <= "9" }
}

enum EvalError: Error {
    case syntax
    case math
}

private enum Tok: Equatable {
    case num(Double)
    case op(Character)
    case lparen
    case rparen
    case fn(String)
    case post(Character)
    case postInv
    case const(Double)
    case yroot
}

enum Evaluator {
    private static let fnNames = [
        "asinh", "acosh", "atanh",
        "sinh", "cosh", "tanh",
        "asin", "acos", "atan",
        "sin", "cos", "tan",
        "log", "ln"
    ]

    /// variables 保存内部精确数值占位符（如 ⟨1⟩）对应的原始 Double，
    /// 避免把格式化后的显示字符串写回表达式造成精度丢失。
    static func evaluate(_ input: String, radians: Bool,
                         variables: [String: Double] = [:]) -> Double? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let tokens = tokenize(trimmed, variables: variables), !tokens.isEmpty else { return nil }
        var parser = Parser(tokens: tokens, radians: radians)
        do {
            let value = try parser.parse()
            guard value.isFinite else { return nil }
            return value
        } catch {
            return nil
        }
    }

    private static func tokenize(_ input: String, variables: [String: Double]) -> [Tok]? {
        let chars = Array(input)
        var i = 0
        var out: [Tok] = []

        while i < chars.count {
            let c = chars[i]

            if c == " " {
                i += 1
                continue
            }

            if c == "⟨" {
                var j = i + 1
                var name = "⟨"
                while j < chars.count, chars[j].isASCIIDigit {
                    name.append(chars[j])
                    j += 1
                }
                guard j < chars.count, chars[j] == "⟩", name.count > 1,
                      let value = variables[name + "⟩"] else { return nil }
                out.append(.const(value))
                i = j + 1
                continue
            }

            if c.isASCIIDigit || c == "." {
                var s = ""
                var seenDot = false
                while i < chars.count {
                    let ch = chars[i]
                    if ch.isASCIIDigit {
                        s.append(ch)
                        i += 1
                    } else if ch == "." {
                        if seenDot { break }
                        seenDot = true
                        s.append(ch)
                        i += 1
                    } else if ch == "E" {
                        var j = i + 1
                        var signChar: Character?
                        if j < chars.count, chars[j] == "−" || chars[j] == "-" || chars[j] == "+" {
                            signChar = chars[j]
                            j += 1
                        }
                        var digits = 0
                        while j < chars.count, chars[j].isASCIIDigit {
                            j += 1
                            digits += 1
                        }
                        if digits > 0 {
                            s.append("e")
                            if let sc = signChar {
                                s.append(sc == "−" ? "-" : sc)
                            }
                            i += 1
                            if signChar != nil { i += 1 }
                            continue
                        }
                        break
                    } else {
                        break
                    }
                }
                guard let v = Double(s) else { return nil }
                out.append(.num(v))
                continue
            }

            switch c {
            case "(":
                out.append(.lparen)
                i += 1
            case ")":
                out.append(.rparen)
                i += 1
            case "+":
                out.append(.op("+"))
                i += 1
            case "−", "-":
                out.append(.op("−"))
                i += 1
            case "×", "*":
                out.append(.op("×"))
                i += 1
            case "÷", "/":
                out.append(.op("÷"))
                i += 1
            case "^":
                out.append(.op("^"))
                i += 1
            case "²", "³", "!", "%":
                out.append(.post(c))
                i += 1
            case "π":
                out.append(.const(Double.pi))
                i += 1
            case "√":
                out.append(.fn("sqrt"))
                i += 1
            case "∛":
                out.append(.fn("cbrt"))
                i += 1
            case "ʸ":
                if i + 1 < chars.count, chars[i + 1] == "√" {
                    out.append(.yroot)
                    i += 2
                } else {
                    return nil
                }
            case "⁻":
                if i + 1 < chars.count, chars[i + 1] == "¹" {
                    out.append(.postInv)
                    i += 2
                } else {
                    return nil
                }
            default:
                if c.isLetter {
                    let rest = String(chars[i...])
                    if let name = fnNames.first(where: { rest.hasPrefix($0) }) {
                        out.append(.fn(name))
                        i += name.count
                    } else if c == "e" {
                        out.append(.const(2.718281828459045))
                        i += 1
                    } else {
                        return nil
                    }
                } else {
                    return nil
                }
            }
        }
        return insertImplicitMultiplication(out)
    }

    /// 相邻的两个值（数字/常量/括号/函数）之间自动补乘号，例如 2π、0π、π2、2sin(30)
    private static func insertImplicitMultiplication(_ tokens: [Tok]) -> [Tok] {
        func endsValue(_ t: Tok) -> Bool {
            switch t {
            case .num, .const, .rparen, .post, .postInv: return true
            default: return false
            }
        }
        func startsValue(_ t: Tok) -> Bool {
            switch t {
            case .num, .const, .lparen, .fn: return true
            default: return false
            }
        }
        var out: [Tok] = []
        for t in tokens {
            if let prev = out.last, endsValue(prev), startsValue(t) {
                out.append(.op("×"))
            }
            out.append(t)
        }
        return out
    }
}

private struct Parser {
    let tokens: [Tok]
    var i = 0
    let radians: Bool

    mutating func parse() throws -> Double {
        let value = try parseExpression()
        if i != tokens.count { throw EvalError.syntax }
        return value
    }

    private mutating func parseExpression() throws -> Double {
        var value = try parseTerm()
        while i < tokens.count {
            guard case .op(let c) = tokens[i], c == "+" || c == "−" else { break }
            i += 1
            let rhs = try parseTerm()
            value = c == "+" ? value + rhs : value - rhs
        }
        return value
    }

    private mutating func parseTerm() throws -> Double {
        var value = try parseFactor()
        while i < tokens.count {
            guard case .op(let c) = tokens[i], c == "×" || c == "÷" else { break }
            i += 1
            let rhs = try parseFactor()
            if c == "×" {
                value = value * rhs
            } else {
                if rhs == 0 { throw EvalError.math }
                value = value / rhs
            }
        }
        return value
    }

    private mutating func parseFactor() throws -> Double {
        // 一元负号优先级低于幂和后缀（主流约定）：−3^2 = −(3^2) = −9，−3! = −(3!) = −6
        if i < tokens.count, case .op(let c) = tokens[i], c == "−" {
            i += 1
            return -(try parseFactor())
        }
        if i < tokens.count, case .op(let c) = tokens[i], c == "+" {
            i += 1
            return try parseFactor()
        }
        let base = try parseUnary()
        guard i < tokens.count else { return base }
        if case .op(let c) = tokens[i], c == "^" {
            i += 1
            let exponent = try parseFactor()
            return powReal(base, exponent)
        }
        if case .yroot = tokens[i] {
            // xʸ√y：base 是被开方数 x，后面的因子是根指数 y，如 27ʸ√3 = 3
            i += 1
            let rootIndex = try parseFactor()
            if rootIndex == 0 { throw EvalError.math }
            return powReal(base, 1.0 / rootIndex)
        }
        return base
    }

    private mutating func parseUnary() throws -> Double {
        var value = try parsePrimary()
        while i < tokens.count {
            if case .post(let c) = tokens[i] {
                i += 1
                value = try applyPost(c, value)
            } else if case .postInv = tokens[i] {
                i += 1
                if value == 0 { throw EvalError.math }
                value = 1.0 / value
            } else {
                break
            }
        }
        return value
    }

    private mutating func parsePrimary() throws -> Double {
        guard i < tokens.count else { throw EvalError.syntax }
        let tok = tokens[i]
        switch tok {
        case .num(let v):
            i += 1
            return v
        case .const(let v):
            i += 1
            return v
        case .lparen:
            i += 1
            let value = try parseExpression()
            guard i < tokens.count, case .rparen = tokens[i] else { throw EvalError.syntax }
            i += 1
            return value
        case .fn(let name):
            i += 1
            guard i < tokens.count, case .lparen = tokens[i] else { throw EvalError.syntax }
            i += 1
            let argument = try parseExpression()
            guard i < tokens.count, case .rparen = tokens[i] else { throw EvalError.syntax }
            i += 1
            return try applyFn(name, argument)
        default:
            throw EvalError.syntax
        }
    }

    /// 实数幂：负底数配分母为奇数的分数指数有实数结果，
    /// 如 (−8)^(1/3) = −2、(−8)^(2/3) = 4，pow 本身会返回 NaN。
    private func powReal(_ base: Double, _ exponent: Double) -> Double {
        if base >= 0 || exponent == exponent.rounded() {
            return pow(base, exponent)
        }
        // 指数近似 p/q（q 为奇数）时按实数根处理，符号由 p 的奇偶决定
        for q in stride(from: 1, through: 99, by: 2) {
            let p = exponent * Double(q)
            if abs(p - p.rounded()) < 1e-9 {
                let magnitude = pow(-base, exponent)
                return Int(p.rounded()) % 2 == 0 ? magnitude : -magnitude
            }
        }
        return pow(base, exponent)
    }

    private func toRadians(_ x: Double) -> Double {
        radians ? x : x * Double.pi / 180.0
    }

    private func fromRadians(_ x: Double) -> Double {
        radians ? x : x * 180.0 / Double.pi
    }

    private func applyFn(_ name: String, _ x: Double) throws -> Double {
        switch name {
        case "sqrt":
            guard x >= 0 else { throw EvalError.math }
            return sqrt(x)
        case "cbrt":
            return cbrt(x)
        case "ln":
            guard x > 0 else { throw EvalError.math }
            return log(x)
        case "log":
            guard x > 0 else { throw EvalError.math }
            return log10(x)
        case "sin":
            return sin(toRadians(x))
        case "cos":
            return cos(toRadians(x))
        case "tan":
            // tan 在 π/2 + kπ 处无定义；浮点 tan(90°) 会给出 1.6e16 这样的假结果
            let angle = toRadians(x)
            let reduced = angle.truncatingRemainder(dividingBy: Double.pi)
            if abs(abs(reduced) - Double.pi / 2) < 1e-12 {
                throw EvalError.math
            }
            return tan(angle)
        case "asin":
            guard x >= -1, x <= 1 else { throw EvalError.math }
            return fromRadians(asin(x))
        case "acos":
            guard x >= -1, x <= 1 else { throw EvalError.math }
            return fromRadians(acos(x))
        case "atan":
            return fromRadians(atan(x))
        case "sinh":
            return sinh(x)
        case "cosh":
            return cosh(x)
        case "tanh":
            return tanh(x)
        case "asinh":
            return asinh(x)
        case "acosh":
            guard x >= 1 else { throw EvalError.math }
            return acosh(x)
        case "atanh":
            guard x > -1, x < 1 else { throw EvalError.math }
            return atanh(x)
        default:
            throw EvalError.syntax
        }
    }

    private func applyPost(_ c: Character, _ x: Double) throws -> Double {
        switch c {
        case "²":
            return x * x
        case "³":
            return x * x * x
        case "%":
            return x / 100.0
        case "!":
            guard x >= 0, x <= 170, x == x.rounded() else { throw EvalError.math }
            var result = 1.0
            var n = Int(x)
            while n > 1 {
                result *= Double(n)
                n -= 1
            }
            return result
        default:
            throw EvalError.syntax
        }
    }
}
