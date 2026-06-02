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

        // 2. Sin condición automática → estratificar con calculadora HEARTS / OT PSCV 2017.
        if let manual = patient.manualRiskCategory {
            return .manual(manual)
        }
        return .undetermined(warnings: [
            "Sin condiciones de riesgo alto automático. Estratifique el RCV con la calculadora HEARTS / OT PSCV 2017 e ingrese el nivel (bajo / moderado / alto)."
        ])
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
        if patient.hasHeartFailure {
            reasons.append("Insuficiencia cardíaca.")
        }
        if patient.hasDiabetes {
            reasons.append("Diabetes Mellitus 2 (Vía Clínica DM2: riesgo CV alto o muy alto).")
        }
        if patient.hasDM2WithOrganDamage {
            reasons.append("DM2 con daño de órgano blanco (nefropatía, retinopatía, neuropatía autonómica o enfermedad vascular).")
        }

        let ercAvanzada = patient.hasAdvancedCKD
            || (patient.eGFR.map { $0 < 45 } ?? false)
            || (patient.racMgG.map { $0 > 300 } ?? false)
        if ercAvanzada {
            reasons.append("Enfermedad renal crónica avanzada (VFGe <45 mL/min/1,73m² o RAC >300 mg/g).")
        }

        // FUENTE: OT PSCV 2017, Anexo 9 — criterios independientes de alto riesgo CV
        if patient.isRefractoryHTN {
            reasons.append("HTA refractaria (PA ≥140/90 con ≥3 fármacos antihipertensivos incluido diurético, en dosis máximas toleradas).")
        }
        if let ldl = patient.ldlMgDL, ldl > 190 {
            reasons.append("Dislipidemia severa (LDL \(Int(ldl)) mg/dL — umbral >190 mg/dL).")
        }

        return reasons
    }
}
