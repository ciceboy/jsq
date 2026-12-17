import Foundation

enum CalcKey: Hashable {
    case digit(String)
    case dot
    case add
    case subtract
    case multiply
    case divide
    case equals
    case clear
    case backspace
    case percent
    case sign
    case openParen
    case closeParen
    /// 直接向表达式追加一段文本，例如 "sin("、"²"、"^"、"π"。
    case insert(String)
    case memoryClear
    case memoryAdd
    case memorySubtract
    case memoryRecall
    case random
    case toggleAngle
    case second
}

enum CalcMode: String {
    case basic
    case scientific
}
