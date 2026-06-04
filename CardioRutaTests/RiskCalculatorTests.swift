import XCTest
@testable import Via_Clinica

// MARK: - Tests de la estratificación de RCV (pesquisa prioritaria de riesgo alto)
//
// La calculadora prioriza la pesquisa de condiciones que, por sí solas, determinan
// Riesgo Alto. Si alguna está presente, se omiten los demás indicadores.

final class RiskCalculatorTests: XCTestCase {

    let calculator = RiskCalculator.shared

    // MARK: - Riesgo alto automático

    func testAutoHigh_EstablishedCVD() {
        var p = Patient()
        p.hasEstablishedCVD = true
        let r = calculator.calculate(patient: p)
        XCTAssertTrue(r.isAutoHigh)
        XCTAssertEqual(r.category, .alto)
        XCTAssertFalse(r.autoHighReasons.isEmpty)
        XCTAssertFalse(r.needsExternalStratification)
    }

    func testAutoHigh_Diabetes() {
        var p = Patient()
        p.hasDiabetes = true
        let r = calculator.calculate(patient: p)
        XCTAssertTrue(r.isAutoHigh)
        XCTAssertEqual(r.category, .alto)
    }

    func testAutoHigh_AcuteMI() {
        var p = Patient()
        p.hasAcuteMI = true
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testHeartFailure_isNotAutoHigh() {
        // IC NO es criterio de alto riesgo en la OT (Anexo 9); es exclusión de la Vía HTA.
        var p = Patient()
        p.hasHeartFailure = true
        XCTAssertFalse(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_albuminuriaA2() {
        // RAC ≥30 (albuminuria) → alto automático (OT Anexo 9).
        var p = Patient()
        p.racMgG = 50
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_eGFRBelow45() {
        var p = Patient()
        p.eGFR = 38
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_RACAboveA3() {
        var p = Patient()
        p.racMgG = 350
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testMultipleConditions_listsAllReasons() {
        var p = Patient()
        p.hasDiabetes = true
        p.hasEstablishedCVD = true
        let r = calculator.calculate(patient: p)
        XCTAssertTrue(r.isAutoHigh)
        XCTAssertGreaterThanOrEqual(r.autoHighReasons.count, 2)
    }

    // MARK: - Sin condición automática → estimación por Framingham (Anexo 9)

    func testNoAutoHigh_missingCholesterol_needsData() {
        let p = Patient() // sin condiciones y sin colesterol total
        let r = calculator.calculate(patient: p)
        XCTAssertFalse(r.isAutoHigh)
        XCTAssertNil(r.category)
        XCTAssertTrue(r.needsExternalStratification)
    }

    func testNoAutoHigh_estimatesLowRisk() {
        // Mujer, 40, no fumadora, 110/70, col 150 → 1% → Bajo (no auto-alto).
        var p = Patient()
        p.sex = .female; p.age = 40; p.isSmoker = false
        p.sbp = 110; p.dbp = 70; p.totalCholesterol = 150
        let r = calculator.calculate(patient: p)
        XCTAssertFalse(r.isAutoHigh)
        XCTAssertEqual(r.category, .bajo)
        XCTAssertEqual(r.riskPercent, 1)
        XCTAssertFalse(r.needsExternalStratification)
    }

    func testNoAutoHigh_estimatesHighRisk() {
        // Hombre, 70, fumador, 170/105, col 300 → 17% → Alto (por tabla, no auto-alto).
        var p = Patient()
        p.sex = .male; p.age = 70; p.isSmoker = true
        p.sbp = 170; p.dbp = 105; p.totalCholesterol = 300
        let r = calculator.calculate(patient: p)
        XCTAssertFalse(r.isAutoHigh)
        XCTAssertEqual(r.category, .alto)
        XCTAssertTrue(r.isHigh)
    }

    func testNoAutoHigh_ageOutOfRange_needsClinicalJudgment() {
        // 30 años: fuera del rango validado de las tablas (35-74).
        var p = Patient()
        p.age = 30; p.totalCholesterol = 200
        let r = calculator.calculate(patient: p)
        XCTAssertNil(r.category)
        XCTAssertTrue(r.needsExternalStratification)
    }

    func testModifier_bumpsCategory() {
        // Caso base Bajo + síndrome metabólico → sube a Moderado, con advertencia.
        var p = Patient()
        p.sex = .female; p.age = 40; p.isSmoker = false
        p.sbp = 110; p.dbp = 70; p.totalCholesterol = 150
        p.metabolicSyndrome = true
        let r = calculator.calculate(patient: p)
        XCTAssertEqual(r.category, .moderado)
        XCTAssertFalse(r.warnings.isEmpty)
    }

    // MARK: - Categorías

    func testRiskCategoryOrdering() {
        XCTAssertTrue(RiskCategory.bajo < RiskCategory.moderado)
        XCTAssertTrue(RiskCategory.moderado < RiskCategory.alto)
        XCTAssertEqual(RiskCategory.allCases.count, 3)
    }
}
