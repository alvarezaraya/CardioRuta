import Foundation

// MARK: - Estratificación de Riesgo Cardiovascular (RCV)
//
// Diseño (decisión del autor): pesquisa PRIORITARIA de condiciones que, por sí solas,
// determinan Riesgo Alto. Si alguna está presente, se OMITEN los demás indicadores y
// se entrega el riesgo final (Alto) de inmediato.
//
// FUENTE de las condiciones automáticas (las tres vías clínicas chilenas):
//   - Vía Clínica HTA: grupo "HTA + ECV conocida"; umbral de inicio ≥130 por DM,
//     albuminuria ≥30 mg/g, RCV alto o ECV establecida.
//   - Vía Clínica DM2: "Estratificar riesgo ALTO o MUY ALTO" en toda persona con DM2.
//   - Vía Clínica ERC: ERC (especialmente avanzada) como amplificador de riesgo CV.

final class RiskCalculator {

    static let shared = RiskCalculator()
    private init() {}

    func calculate(patient: Patient) -> RiskResult {
        // 1. PESQUISA PRIORITARIA: condiciones de riesgo alto automático.
        let reasons = autoHighRiskReasons(patient: patient)
        if !reasons.isEmpty {
            // Se omiten los demás indicadores y se entrega el riesgo final.
            return .autoHigh(reasons: reasons)
        }

        // 2. Sin condición automática → estimar por las tablas de Framingham-Chile con los
        //    datos ingresados en el formulario (OT PSCV 2017, Anexo 9).
        guard let chol = patient.totalCholesterol else {
            return .undetermined(warnings: [
                "Ingrese el colesterol total para estimar el RCV por las tablas de Framingham (OT PSCV 2017, Anexo 9)."
            ])
        }
        guard let estimate = PSCVCalculator.shared.calculate(
            sex: patient.sex == .male ? .male : .female,
            age: patient.age,
            smoker: patient.isSmoker,
            sbp: patient.sbp,
            dbp: patient.dbp ?? 80,
            cholesterolMgdl: chol,
            hdlMgdl: patient.hdlCholesterol,
            prematureFamilyCVD: patient.prematureFamilyCVD,
            metabolicSyndrome: patient.metabolicSyndrome
        ) else {
            return .undetermined(warnings: [
                "Las tablas de Framingham (Anexo 9) están validadas de 35 a 74 años. Fuera de ese rango, estratifique con criterio clínico."
            ])
        }

        var warnings: [String] = []
        if estimate.bumpedByModifier {
            warnings.append("Categoría ajustada de \(estimate.baseCategory.shortName) a \(estimate.category.shortName) por un modificador (ECV prematura familiar o síndrome metabólico).")
        }
        return .estimated(category: estimate.category, riskPercent: estimate.riskPercent, warnings: warnings)
    }

    // MARK: - Condiciones de riesgo alto automático (pesquisa prioritaria)

    private func autoHighRiskReasons(patient: Patient) -> [String] {
        var reasons: [String] = []

        if patient.hasEstablishedCVD {
            reasons.append("ECV establecida (IAM, AVC isquémico, angina, revascularización coronaria/periférica o EAP).")
        }
        if patient.hasAcuteMI {
            reasons.append("Infarto agudo al miocardio (IAM).")
        }
        // Nota: la insuficiencia cardíaca NO es un criterio independiente de alto riesgo en la
        // OT PSCV 2017 (Anexo 9). Se trata como exclusión de la Vía Clínica HTA (ver
        // HypertensionProtocol.exclusionReasons), no como determinante de RCV alto.
        if patient.hasDiabetes {
            reasons.append("Diabetes Mellitus tipo II (Vía Clínica DM2: riesgo CV alto o muy alto).")
        }

        // ERC avanzada (etapa 3+): por el flag del cribado o por los valores precisos VFGe/RAC.
        // El umbral de VFGe depende de la edad (mapa KDIGO): <45 en ≥65 años, <60 en <65.
        let ercAvanzada = patient.hasAdvancedCKD || patient.hasAdvancedCKDByValues
        if ercAvanzada {
            reasons.append("Enfermedad renal crónica (VFGe <\(Int(patient.advancedCKDThresholdEGFR)) mL/min/1,73m² o albuminuria RAC ≥30 mg/g).")
        }

        // FUENTE: OT PSCV 2017, Anexo 9 — criterios independientes de alto riesgo CV
        if patient.isRefractoryHTN {
            reasons.append("HTA refractaria (PA ≥140/90 con ≥3 fármacos antihipertensivos incluido diurético, en dosis máximas toleradas).")
        }
        if patient.hasSevereDyslipidemia {
            reasons.append("Dislipidemia severa (Col-LDL >190 mg/dL).")
        }

        return reasons
    }
}
