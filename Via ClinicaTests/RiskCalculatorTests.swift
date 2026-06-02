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

    func testAutoHigh_RecentMI() {
        var p = Patient()
        p.hasRecentMI = true
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_HeartFailure() {
        var p = Patient()
        p.hasHeartFailure = true
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_DM2OrganDamage() {
        var p = Patient()
        p.hasDM2WithOrganDamage = true
        XCTAssertTrue(calculator.calculate(patient: p).isAutoHigh)
    }

    func testAutoHigh_AdvancedCKD_flag() {
        var p = Patient()
        p.hasAdvancedCKD = true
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

    // MARK: - Sin condición automática

    func testNoAutoHigh_NeedsStratification() {
        let p = Patient() // sin condiciones
        let r = calculator.calculate(patient: p)
        XCTAssertFalse(r.isAutoHigh)
        XCTAssertNil(r.category)
        XCTAssertTrue(r.needsExternalStratification)
    }

    func testNoAutoHigh_ManualCategoryRespected() {
        var p = Patient()
        p.manualRiskCategory = .moderado
        let r = calculator.calculate(patient: p)
        XCTAssertFalse(r.isAutoHigh)
        XCTAssertEqual(r.category, .moderado)
        XCTAssertFalse(r.needsExternalStratification)
        XCTAssertFalse(r.isHigh)
    }

    func testManualAlto_isHigh() {
        var p = Patient()
        p.manualRiskCategory = .alto
        XCTAssertTrue(calculator.calculate(patient: p).isHigh)
    }

    // MARK: - Categorías

    func testRiskCategoryOrdering() {
        XCTAssertTrue(RiskCategory.bajo < RiskCategory.moderado)
        XCTAssertTrue(RiskCategory.moderado < RiskCategory.alto)
        XCTAssertEqual(RiskCategory.allCases.count, 3)
    }
}
