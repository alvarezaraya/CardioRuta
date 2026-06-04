import XCTest
@testable import Via_Clinica

// MARK: - Tests de la calculadora PSCV (Framingham adaptado a Chile, Anexo 9)
//
// Verifican: celdas conocidas de la tabla, bandas de PA/colesterol/edad,
// ajuste por HDL y modificadores de categoría. Determinista, sin dependencias externas.

final class PSCVCalculatorTests: XCTestCase {

    let calc = PSCVCalculator.shared

    // MARK: - Bandas

    func testAgeBand() {
        XCTAssertEqual(PSCVCalculator.ageBand(40), 1)
        XCTAssertEqual(PSCVCalculator.ageBand(50), 2)
        XCTAssertEqual(PSCVCalculator.ageBand(60), 3)
        XCTAssertEqual(PSCVCalculator.ageBand(70), 4)
        XCTAssertNil(PSCVCalculator.ageBand(30))   // <35: fuera de rango
        XCTAssertNil(PSCVCalculator.ageBand(80))   // ≥75: fuera de rango
    }

    func testBPBand_takesHigherOfSystolicAndDiastolic() {
        XCTAssertEqual(PSCVCalculator.bpBand(sbp: 110, dbp: 70), 1)
        XCTAssertEqual(PSCVCalculator.bpBand(sbp: 125, dbp: 95), 4)  // dia manda
        XCTAssertEqual(PSCVCalculator.bpBand(sbp: 170, dbp: 70), 5)  // sys manda
    }

    func testCholBand() {
        XCTAssertEqual(PSCVCalculator.cholBand(150), 1)
        XCTAssertEqual(PSCVCalculator.cholBand(199), 2)
        XCTAssertEqual(PSCVCalculator.cholBand(239), 3)
        XCTAssertEqual(PSCVCalculator.cholBand(279), 4)
        XCTAssertEqual(PSCVCalculator.cholBand(300), 5)
    }

    // MARK: - Celdas conocidas de la tabla (Anexo 9)

    func testCell_lowRiskWoman() {
        // Mujer, no fumadora, 40 años, 110/70, col 150 → 1% (bajo)
        let r = calc.calculate(sex: .female, age: 40, smoker: false,
                               sbp: 110, dbp: 70, cholesterolMgdl: 150, hdlMgdl: nil)
        XCTAssertEqual(r?.riskPercent, 1)
        XCTAssertEqual(r?.category, .bajo)
    }

    func testCell_highRiskSmokerMan() {
        // Hombre, fumador, 70 años, 170/105, col 300 → 17% (alto)
        let r = calc.calculate(sex: .male, age: 70, smoker: true,
                               sbp: 170, dbp: 105, cholesterolMgdl: 300, hdlMgdl: nil)
        XCTAssertEqual(r?.riskPercent, 17)
        XCTAssertEqual(r?.category, .alto)
    }

    func testCell_moderateRiskMan() {
        // Hombre, no fumador, 60 años, 145/92, col 250 → 5% (moderado)
        let r = calc.calculate(sex: .male, age: 60, smoker: false,
                               sbp: 145, dbp: 92, cholesterolMgdl: 250, hdlMgdl: nil)
        XCTAssertEqual(r?.riskPercent, 5)
        XCTAssertEqual(r?.category, .moderado)
    }

    func testOutOfAgeRange_returnsNil() {
        XCTAssertNil(calc.calculate(sex: .male, age: 30, smoker: false,
                                    sbp: 130, dbp: 80, cholesterolMgdl: 200, hdlMgdl: nil))
        XCTAssertNil(calc.calculate(sex: .female, age: 82, smoker: false,
                                    sbp: 130, dbp: 80, cholesterolMgdl: 200, hdlMgdl: nil))
    }

    // MARK: - Ajuste por HDL (Anexo 9)

    func testHDL_below35_multipliesBy1_5() {
        // Hombre fumador 55-64, 150/95, col 300 → 10% base; HDL 30 → ×1,5 = 15%
        let r = calc.calculate(sex: .male, age: 60, smoker: true,
                               sbp: 150, dbp: 95, cholesterolMgdl: 300, hdlMgdl: 30)
        XCTAssertEqual(r?.riskPercent, 15)
        XCTAssertEqual(r?.category, .alto)
    }

    func testHDL_atOrAbove60_halvesRisk() {
        // Hombre fumador 65-74, 125/82, col 250 → 8% base; HDL 65 → ×0,5 = 4%
        let r = calc.calculate(sex: .male, age: 70, smoker: true,
                               sbp: 125, dbp: 82, cholesterolMgdl: 250, hdlMgdl: 65)
        XCTAssertEqual(r?.riskPercent, 4)
        XCTAssertEqual(r?.category, .bajo)
    }

    // MARK: - Modificadores de categoría

    func testModifier_metabolicSyndrome_bumpsModerateToHigh() {
        let r = calc.calculate(sex: .male, age: 60, smoker: false,
                               sbp: 145, dbp: 92, cholesterolMgdl: 250, hdlMgdl: nil,
                               prematureFamilyCVD: false, metabolicSyndrome: true)
        XCTAssertEqual(r?.baseCategory, .moderado)
        XCTAssertEqual(r?.category, .alto)
        XCTAssertEqual(r?.bumpedByModifier, true)
    }

    func testModifier_prematureFamilyCVD_bumpsLowToModerate() {
        let r = calc.calculate(sex: .female, age: 40, smoker: false,
                               sbp: 110, dbp: 70, cholesterolMgdl: 150, hdlMgdl: nil,
                               prematureFamilyCVD: true, metabolicSyndrome: false)
        XCTAssertEqual(r?.baseCategory, .bajo)
        XCTAssertEqual(r?.category, .moderado)
        XCTAssertEqual(r?.bumpedByModifier, true)
    }

    func testModifier_doesNotBumpAbove_high() {
        // Alto por tabla: el modificador no sube más allá de Alto.
        let r = calc.calculate(sex: .male, age: 70, smoker: true,
                               sbp: 170, dbp: 105, cholesterolMgdl: 300, hdlMgdl: nil,
                               metabolicSyndrome: true)
        XCTAssertEqual(r?.category, .alto)
        XCTAssertEqual(r?.bumpedByModifier, false)
    }

    // MARK: - Clasificación

    func testCategorizeBoundaries() {
        XCTAssertEqual(PSCVCalculator.categorize(4), .bajo)
        XCTAssertEqual(PSCVCalculator.categorize(5), .moderado)
        XCTAssertEqual(PSCVCalculator.categorize(9), .moderado)
        XCTAssertEqual(PSCVCalculator.categorize(10), .alto)
    }
}
