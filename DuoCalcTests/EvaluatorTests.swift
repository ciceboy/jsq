import XCTest
@testable import DuoCalc

final class EvaluatorTests: XCTestCase {
    private func eval(_ input: String, radians: Bool = false,
                      variables: [String: Double] = [:]) -> Double? {
        Evaluator.evaluate(input, radians: radians, variables: variables)
    }

    func testPrecedenceAndParentheses() {
        XCTAssertEqual(eval("1+2×3"), 7)
        XCTAssertEqual(eval("(1+2)×3"), 9)
        XCTAssertEqual(eval("2^3^2"), 512) // 幂运算右结合
    }

    /// 一元负号优先级低于幂和阶乘（主流约定）：−3^2 = −(3^2) = −9
    func testUnaryMinusLowerPrecedenceThanPower() {
        XCTAssertEqual(eval("−3^2") ?? 0, -9, accuracy: 1e-12)
        XCTAssertEqual(eval("−2^3") ?? 0, -8, accuracy: 1e-12)
        XCTAssertEqual(eval("2^−3") ?? 0, 0.125, accuracy: 1e-12)
        XCTAssertEqual(eval("−2^−2") ?? 0, -0.25, accuracy: 1e-12)
        XCTAssertEqual(eval("−3!") ?? 0, -6, accuracy: 1e-12)
        XCTAssertEqual(eval("−1+2") ?? 0, 1, accuracy: 1e-12)
        XCTAssertEqual(eval("2×−3") ?? 0, -6, accuracy: 1e-12)
    }

    func testImplicitMultiplication() {
        XCTAssertEqual(eval("2π") ?? 0, 2 * Double.pi, accuracy: 1e-12)
        XCTAssertEqual(eval("(1+1)(2+1)"), 6)
        XCTAssertEqual(eval("2sin(30)") ?? 0, 1, accuracy: 1e-12)
    }

    func testFunctionsDegreesAndRadians() {
        XCTAssertEqual(eval("sin(90)") ?? 0, 1, accuracy: 1e-12)
        XCTAssertEqual(eval("asin(1)") ?? 0, 90, accuracy: 1e-12)
        XCTAssertEqual(eval("sin(π÷2)", radians: true) ?? 0, 1, accuracy: 1e-12)
        XCTAssertEqual(eval("log(1000)") ?? 0, 3, accuracy: 1e-12)
        XCTAssertEqual(eval("√(16)"), 4)
    }

    func testPostfixOperators() {
        XCTAssertEqual(eval("5!"), 120)
        XCTAssertEqual(eval("50%") ?? 0, 0.5, accuracy: 1e-12)
        XCTAssertEqual(eval("3²+2³"), 17)
        XCTAssertEqual(eval("4⁻¹") ?? 0, 0.25, accuracy: 1e-12)
    }

    func testScientificNotationUppercaseE() {
        XCTAssertEqual(eval("1.5E3"), 1500)
        XCTAssertEqual(eval("1.5E−3") ?? 0, 0.0015, accuracy: 1e-15)
    }

    func testPreciseVariablePlaceholder() {
        let third = 1.0 / 3.0
        XCTAssertEqual(eval("⟨1⟩×3", variables: ["⟨1⟩": third]) ?? 0, 1, accuracy: 1e-15)
        XCTAssertNil(eval("⟨9⟩×3", variables: ["⟨1⟩": third]))
    }

    func testYRootOperandOrder() {
        // xʸ√y：前数是被开方数，后数是根指数
        XCTAssertEqual(eval("27ʸ√3") ?? 0, 3, accuracy: 1e-12)
        XCTAssertEqual(eval("16ʸ√2") ?? 0, 4, accuracy: 1e-12)
        XCTAssertNil(eval("16ʸ√0"))
    }

    func testNegativeOddRoots() {
        XCTAssertEqual(eval("(−8)ʸ√3") ?? 0, -2, accuracy: 1e-12)
        XCTAssertEqual(eval("(−8)^(1÷3)") ?? 0, -2, accuracy: 1e-12)
        XCTAssertEqual(eval("(−8)^(2÷3)") ?? 0, 4, accuracy: 1e-12)
        XCTAssertNil(eval("(−4)^(1÷2)"))
    }

    func testTanUndefinedAtRightAngles() {
        XCTAssertNil(eval("tan(90)"))
        XCTAssertNil(eval("tan(270)"))
        XCTAssertNil(eval("tan(−90)"))
        XCTAssertNil(eval("tan(π÷2)", radians: true))
        XCTAssertEqual(eval("tan(45)") ?? 0, 1, accuracy: 1e-12)
    }

    func testErrorsReturnNil() {
        XCTAssertNil(eval("1÷0"))
        XCTAssertNil(eval("√(−1)"))
        XCTAssertNil(eval("1+"))
        XCTAssertNil(eval(""))
        XCTAssertNil(eval("sin(90"))
    }
}
