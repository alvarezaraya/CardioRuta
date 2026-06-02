import Foundation

// MARK: - Módulo Dislipidemia
// FUENTE: Marco chileno GES + referencias ESC/EAS 2025 (según decisión del autor del proyecto).
// [REQUIERE DECISIÓN DEL AUTOR: ¿marco GES vigente o ESC/EAS 2025? — ver PLAN §3]
// ⚠️  Valores de metas de LDL e intensidad de estatina son PLACEHOLDER hasta esa decisión.

final class DyslipidemiaModule {

    static let shared = DyslipidemiaModule()
    private init() {}

    func evaluate(patient: Patient, riskResult: RiskResult) -> DyslipidemiaConduct {
        let (target, intensity, statin) = conductByCategory(riskResult.category, patient: patient)

        var notes: [String] = [
            "⚠️ Metas de LDL pendientes de confirmación en fuente primaria (GES o ESC/EAS 2025).",
            "El autor del proyecto debe seleccionar el marco antes de activar este módulo clínicamente."
        ]
        if patient.hasDiabetes {
            notes.append("DM2: meta de LDL más estricta independientemente de la categoría de riesgo CV.")
        }
        if patient.hasAdvancedCKD {
            notes.append("ERC: estatinas reducen eventos CV; cuidado con miopatía en ERC avanzada — Vía Clínica ERC MINSAL.")
        }

        return DyslipidemiaConduct(ldlTarget: target, statinIntensity: intensity, recommendedStatin: statin, notes: notes)
    }

    // [PLACEHOLDER — reemplazar con valores extraídos de fuente primaria]
    private func conductByCategory(_ category: RiskCategory, patient: Patient) -> (String, StatinIntensity, String?) {
        switch category {
        case .bajo:
            return ("<100 mg/dL [CONFIRMAR]", .none, nil)
        case .moderado:
            return ("<100 mg/dL [CONFIRMAR]", .moderate, "Atorvastatina 10-20 mg [CONFIRMAR]")
        case .alto:
            return ("<70 mg/dL [CONFIRMAR]", .high, "Atorvastatina 40-80 mg [CONFIRMAR]")
        case .muyAlto:
            return ("<55 mg/dL [CONFIRMAR — ESC/EAS 2025]", .high, "Atorvastatina 40-80 mg o Rosuvastatina 20-40 mg [CONFIRMAR]")
        }
    }
}
