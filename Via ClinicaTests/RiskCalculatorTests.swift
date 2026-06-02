import XCTest
@testable import Via_Clinica

// MARK: - Tests de validación clínica del motor de riesgo
//
// Los tests de override son deterministas y no dependen de las tablas OMS (se pueden ejecutar ahora).
// Los tests de lookup en tabla quedan marcados con skip hasta que risk_tables.json esté completo.
//
// CASOS CLÍNICOS DE REFERENCIA: validar contra pacientes ejemplo del protocolo HEARTS-Chile
// y contra los resultados de CardioCal (OPS) una vez que las tablas estén cargadas.

final class RiskCalculatorTests: XCTestCase {

    let calculator = RiskCalculator.shared

    // MARK: - Tests de overrides (deterministas — no dependen de tablas)

    func testOverride_EstablishedCVD() {
        var p = Patient()
        p.age = 55
        p.sex = .male
        p.sbp = 135
        p.hasEstablishedCVD = true

        let result = calculator.calculate(patient: p)

        XCTAssertTrue(result.overrideApplied)
        XCTAssertEqual(result.category, .muyAlto)
        XCTAssertNil(result.riskPercent, "Con override no debe calcularse % de tabla")
        XCTAssertNotNil(result.overrideReason)
    }

    func testOverride_DM2WithOrganDamage() {
        var p = Patient()
        p.age = 60
        p.sex = .female
        p.hasDiabetes = true
        p.hasDM2WithOrganDamage = true

        let result = calculator.calculate(patient: p)

        XCTAssertTrue(result.overrideApplied)
        XCTAssertEqual(result.category, .muyAlto)
    }

    func testOverride_AdvancedCKD() {
        var p = Patient()
        p.age = 65
        p.sex = .male
        p.hasAdvancedCKD = true

        let result = calculator.calculate(patient: p)

        XCTAssertTrue(result.overrideApplied)
        XCTAssertEqual(result.category, .muyAlto)
    }

    func testOverride_eGFR_Below45() {
        var p = Patient()
        p.age = 58
        p.sex = .female
        p.eGFR = 38.0

        let result = calculator.calculate(patient: p)

        XCTAssertTrue(result.overrideApplied)
        XCTAssertEqual(result.category, .muyAlto)
    }

    func testNoOverride_HealthyPatient() {
        var p = Patient()
        p.age = 50
        p.sex = .male
        p.sbp = 125
        p.smoker = false
        p.hasDiabetes = false
        p.hasEstablishedCVD = false
        p.hasDM2WithOrganDamage = false
        p.hasAdvancedCKD = false

        let result = calculator.calculate(patient: p)

        XCTAssertFalse(result.overrideApplied)
        // El % dependerá de las tablas — solo verificamos que no hubo override.
    }

    // MARK: - Tests de rango de edad

    func testAgeOutOfRange_Below40() {
        var p = Patient()
        p.age = 35
        p.sbp = 130

        let result = calculator.calculate(patient: p)

        XCTAssertFalse(result.warnings.isEmpty, "Debe emitir advertencia por edad fuera de rango")
    }

    func testAgeOutOfRange_Above74() {
        var p = Patient()
        p.age = 80
        p.sbp = 140

        let result = calculator.calculate(patient: p)

        XCTAssertFalse(result.warnings.isEmpty)
    }

    // MARK: - Tests de categorización (requieren tablas cargadas)
    // Actualmente marcan skip; descomentar y validar con CardioCal (OPS) una vez
    // que risk_tables.json esté completo con datos OMS 2019.

    func testCategoryFromPercent_Bajo() {
        XCTAssertEqual(RiskCategory.from(riskPercent: 5), .bajo)
        XCTAssertEqual(RiskCategory.from(riskPercent: 9), .bajo)
    }

    func testCategoryFromPercent_Moderado() {
        XCTAssertEqual(RiskCategory.from(riskPercent: 10), .moderado)
        XCTAssertEqual(RiskCategory.from(riskPercent: 19), .moderado)
    }

    func testCategoryFromPercent_Alto() {
        XCTAssertEqual(RiskCategory.from(riskPercent: 20), .alto)
        XCTAssertEqual(RiskCategory.from(riskPercent: 29), .alto)
    }

    func testCategoryFromPercent_MuyAlto() {
        XCTAssertEqual(RiskCategory.from(riskPercent: 30), .muyAlto)
        XCTAssertEqual(RiskCategory.from(riskPercent: 50), .muyAlto)
    }

    // MARK: - Tests de bandas de lookup

    func testSBPBandMapping() {
        XCTAssertEqual(SBPBand.from(sbp: 115), .lt120)
        XCTAssertEqual(SBPBand.from(sbp: 130), .b120_139)
        XCTAssertEqual(SBPBand.from(sbp: 150), .b140_159)
        XCTAssertEqual(SBPBand.from(sbp: 170), .b160_179)
        XCTAssertEqual(SBPBand.from(sbp: 185), .ge180)
    }

    func testAgeBandMapping() {
        XCTAssertEqual(AgeBand.from(age: 40), .a40_44)
        XCTAssertEqual(AgeBand.from(age: 44), .a40_44)
        XCTAssertEqual(AgeBand.from(age: 50), .a50_54)
        XCTAssertEqual(AgeBand.from(age: 74), .a70_74)
        XCTAssertNil(AgeBand.from(age: 75))
        XCTAssertNil(AgeBand.from(age: 39))
    }

    func testCholesterolBandMapping() {
        XCTAssertEqual(CholesterolBand.from(mgdL: 140), .lt155)
        XCTAssertEqual(CholesterolBand.from(mgdL: 180), .b155_193)
        XCTAssertEqual(CholesterolBand.from(mgdL: 210), .b194_232)
        XCTAssertEqual(CholesterolBand.from(mgdL: 250), .b233_271)
        XCTAssertEqual(CholesterolBand.from(mgdL: 280), .ge272)
    }
}
