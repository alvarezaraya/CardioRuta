import Foundation

// MARK: - Calculadora de riesgo CV
// Lógica: overrides clínicos → lookup tabla OMS 2019 → categorización PSCV.
// FUENTE: WHO CVD risk charts, Lancet Glob Health 2019 (región AMR-B).
//         Overrides: Orientación Técnica PSCV MINSAL; Vía Clínica ERC MINSAL.

final class RiskCalculator {

    static let shared = RiskCalculator()
    private init() {}

    func calculate(patient: Patient) -> RiskResult {
        // 1. Evaluar overrides — siempre antes de consultar tabla
        if let override = evaluateOverrides(patient: patient) {
            return override
        }

        // 2. Validar rango de edad cubierto por la tabla
        guard let ageBand = AgeBand.from(age: patient.age) else {
            return RiskResult(
                riskPercent: nil,
                category: .muyAlto,
                overrideApplied: false,
                overrideReason: nil,
                warnings: ["La tabla OMS 2019 cubre pacientes entre 40 y 74 años. Fuera de rango — use juicio clínico."]
            )
        }

        let sbpBand = SBPBand.from(sbp: patient.sbp)
        let cholBand = patient.totalCholesterolMgdL.map { CholesterolBand.from(mgdL: $0) }

        // 3. Lookup en tabla
        guard let riskPercent = RiskTables.shared.lookup(
            sex: patient.sex,
            hasDiabetes: patient.hasDiabetes,
            smoker: patient.smoker,
            ageBand: ageBand,
            sbpBand: sbpBand,
            cholesterolBand: cholBand
        ) else {
            return RiskResult(
                riskPercent: nil,
                category: .muyAlto,
                overrideApplied: false,
                overrideReason: nil,
                warnings: [
                    "⚠️ Tablas OMS 2019 no cargadas. Confirme que risk_tables.json está incluido en el bundle.",
                    "Resultado no disponible hasta completar extracción de tablas desde fuente primaria."
                ]
            )
        }

        // 4. Advertencias contextuales
        var warnings: [String] = []
        if patient.age < 40 {
            warnings.append("Paciente menor de 40 años: la tabla comienza a los 40. Considere factores de riesgo individuales.")
        }
        if patient.sbp >= 180 {
            warnings.append("PAS ≥180 mmHg: hipertensión severa. Evalúe urgencia/emergencia hipertensiva.")
        }

        return RiskResult.fromTable(percent: riskPercent, warnings: warnings)
    }

    // MARK: - Overrides clínicos de riesgo muy alto
    // Estas condiciones determinan categoría "Muy Alto" independientemente de la tabla.
    // FUENTE: OT PSCV MINSAL; Vía Clínica ERC MINSAL (eGFR <45 o albuminuria A3).

    private func evaluateOverrides(patient: Patient) -> RiskResult? {
        if patient.hasEstablishedCVD {
            return RiskResult.fromOverride(
                reason: "Enfermedad cardiovascular establecida (IAM, AVC isquémico, revascularización coronaria o periférica, etc.)"
            )
        }
        if patient.hasDM2WithOrganDamage {
            return RiskResult.fromOverride(
                reason: "DM2 con daño de órgano blanco (nefropatía, retinopatía, neuropatía autonómica o enfermedad vascular)"
            )
        }
        if patient.hasAdvancedCKD {
            return RiskResult.fromOverride(
                reason: "Enfermedad Renal Crónica avanzada (eGFR <45 mL/min/1.73m² o albuminuria A3 ≥300 mg/g)"
            )
        }
        // Override adicional por eGFR si fue ingresado explícitamente
        if let egfr = patient.eGFR, egfr < 45 {
            return RiskResult.fromOverride(
                reason: "eGFR \(Int(egfr)) mL/min/1.73m²: ERC estadio ≥3b — riesgo CV muy alto por vía clínica ERC MINSAL"
            )
        }
        return nil
    }
}
