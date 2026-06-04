import Foundation

// MARK: - Módulo HTA — Vía Clínica de Hipertensión Arterial (MINSAL / HEARTS Chile)
//
// FUENTE: Infografía oficial "Vía Clínica de Hipertensión Arterial — Para personal de salud",
//         Ministerio de Salud de Chile / HEARTS. RCV según Orientación Técnica PSCV 2017.
//
// Todo el contenido de este archivo está transcrito celda por celda desde ese documento.
// No se incorpora ningún fármaco, dosis, meta ni criterio que no figure en la vía clínica chilena.

final class HypertensionProtocol {

    static let shared = HypertensionProtocol()
    private init() {}

    // MARK: - Algoritmo escalonado fijo
    // FUENTE: Sección C, "Protocolo de tratamiento". Cada paso se reevalúa al mes.
    // *Losartán cada 24 h respaldado en doi:10.1371/journal.pone.0243371 (mejora adherencia).

    private let treatmentSteps: [TreatmentStep] = [
        TreatmentStep(
            number: 1,
            regimen: "Losartán 50 mg/día + Amlodipino 5 mg/día",
            detail: "Iniciar al confirmar el diagnóstico. Reevaluar en 1 mes."
        ),
        TreatmentStep(
            number: 2,
            regimen: "Losartán 100 mg/día + Amlodipino 10 mg/día",
            detail: "Si está fuera de meta tras repetir la medición. Reevaluar en 1 mes."
        ),
        TreatmentStep(
            number: 3,
            regimen: "Losartán 100 mg/día + Amlodipino 10 mg/día + Hidroclorotiazida 25 mg/día",
            detail: "Si está fuera de meta tras repetir la medición. Reevaluar en 1 mes."
        ),
        TreatmentStep(
            number: 4,
            regimen: "Losartán 100 mg/día + Amlodipino 10 mg/día + Hidroclorotiazida 50 mg/día",
            detail: "Si está fuera de meta tras repetir la medición. Reevaluar en 1 mes."
        )
    ]

    private let lifestyleMeasures: [String] = [
        "Evitar el consumo de alcohol.",
        "Mantener índice de masa corporal entre 18,5 y 24,9.",
        "Evitar alimentos altos en sodio.",
        "Realizar al menos 150 minutos de actividad física a la semana.",
        "Mantener una alimentación saludable.",
        "Dejar de fumar y evitar la exposición pasiva al humo del tabaco."
    ]

    private let vaccinations: [String] = [
        "Influenza: toda persona con HTA.",
        "COVID-19: toda persona con HTA.",
        "Neumococo: toda persona ≥ 65 años."
    ]

    // MARK: - Evaluación principal

    func evaluate(patient: Patient, riskResult: RiskResult) -> HTAConduct? {
        // Determinar grupo y umbral de inicio
        let group = patientGroup(patient: patient, riskResult: riskResult)
        let thresholdSBP = group.thresholdSBP

        // ¿El paciente requiere evaluación por la vía? (cumple criterio de HTA/inicio)
        let dbp = patient.dbp ?? 0
        let meetsCriteria = patient.sbp >= thresholdSBP || dbp >= 90
        guard meetsCriteria else { return nil }

        // Criterios "NO APLICA A:" de la vía clínica
        let exclusions = exclusionReasons(patient: patient)
        let applies = exclusions.isEmpty

        var notes: [String] = [
            "Iniciar tratamiento farmacológico inmediatamente al confirmar el diagnóstico de HTA.",
            "Losartán en una toma cada 24 h (respaldado por evidencia; mejora la adherencia).",
            "Evalúe la adherencia al tratamiento en cada visita.",
            "Se recomienda agrupar la medicación en una sola toma."
        ]
        if !applies {
            notes.insert("⚠️ Este paciente cae en uno o más criterios de exclusión de la vía clínica. La vía estandarizada NO aplica; maneje según su condición específica o derive.", at: 0)
        }

        return HTAConduct(
            applies: applies,
            exclusionReasons: exclusions,
            treatmentThreshold: group.thresholdText,
            patientGroup: group.name,
            bpTarget: group.bpTarget,
            aspirinIndicated: group.aspirin,
            statinRecommendation: group.statin,
            steps: treatmentSteps,
            referralNote: "Si el paciente continúa fuera de meta tras el paso 4: consulta con el próximo nivel de atención.",
            followUp: followUpText(riskResult: riskResult),
            lifestyle: lifestyleMeasures,
            vaccinations: vaccinations,
            notes: notes
        )
    }

    // MARK: - Grupos de paciente (columnas de la tabla de la vía clínica)
    // FUENTE: Sección C, tabla "Riesgo cardiovascular":
    //   - Solo HTA:            meta <140/90.
    //   - HTA + DM o HTA + ERC: meta <130/80; estatina moderada (Atorvastatina 20 mg/día).
    //   - HTA + ECV conocida:   meta <130/80; AAS 100 mg/día; estatina alta (Atorvastatina 40-80 mg/día).
    //
    // Umbral de inicio (Sección C): PAS ≥140 / PAD ≥90; o PAS ≥130 en personas con DM
    // y/o albuminuria ≥30 mg/g y/o RCV alto (puntaje ≥10%) y/o ECV establecida.

    private struct Group {
        let name: String
        let bpTarget: String
        let aspirin: Bool
        let statin: String?
        let thresholdSBP: Int
        let thresholdText: String
    }

    private func patientGroup(patient: Patient, riskResult: RiskResult) -> Group {
        // Umbral de inicio reducido a PAS ≥130 si DM, albuminuria (RAC ≥30 mg/g), RCV alto o ECV.
        // La albuminuria se deriva del valor preciso de RAC (sin flag redundante).
        let albuminuria = patient.racMgG.map { $0 >= 30 } ?? false
        let lowerThreshold = patient.hasDiabetes
            || albuminuria
            || riskResult.isHigh
            || patient.hasEstablishedCVD
        let thresholdSBP = lowerThreshold ? 130 : 140
        let thresholdText = lowerThreshold
            ? "PAS ≥130 mmHg (DM, albuminuria ≥30 mg/g, RCV alto ≥10% o ECV establecida) / PAD ≥90 mmHg"
            : "PAS ≥140 mmHg / PAD ≥90 mmHg"

        // ECV conocida tiene prioridad sobre DM/ERC
        if patient.hasEstablishedCVD {
            return Group(
                name: "HTA + ECV conocida",
                bpTarget: "PA < 130/80 mmHg",
                aspirin: true,
                statin: "Estatina dosis alta: Atorvastatina 40 a 80 mg/día",
                thresholdSBP: thresholdSBP,
                thresholdText: thresholdText
            )
        }
        if patient.hasDiabetes || patient.hasConfirmedCKD {
            return Group(
                name: "HTA + DM o ERC",
                bpTarget: "PA < 130/80 mmHg",
                aspirin: false,
                statin: "Estatina dosis moderada: Atorvastatina 20 mg/día",
                thresholdSBP: thresholdSBP,
                thresholdText: thresholdText
            )
        }
        return Group(
            name: "Solo HTA",
            bpTarget: "PA < 140/90 mmHg",
            aspirin: false,
            statin: nil,
            thresholdSBP: thresholdSBP,
            thresholdText: thresholdText
        )
    }

    // MARK: - Criterios de exclusión ("NO APLICA A:")
    // FUENTE: recuadro inferior derecho de la infografía.

    private func exclusionReasons(patient: Patient) -> [String] {
        var reasons: [String] = []
        if patient.isPregnantOrChildbearing {
            reasons.append("Mujer en edad fértil o embarazada.")
        }
        if patient.age >= 80 {
            reasons.append("Persona de 80 años o más.")
        }
        if patient.hasAcuteMI {
            reasons.append("Indicación perentoria: infarto agudo al miocardio (IAM).")
        }
        if patient.hasHeartFailure {
            reasons.append("Indicación perentoria: insuficiencia cardíaca (IC).")
        }
        if let egfr = patient.eGFR, egfr < 30 {
            reasons.append("ERC etapa 4 o 5 (eGFR < 30 mL/min/1,73 m²).")
        }
        if patient.hasSevereHepaticImpairment {
            reasons.append("Insuficiencia hepática grave.")
        }
        if patient.allergyToProtocolDrugs {
            reasons.append("Alergia conocida a alguno de los componentes (losartán, amlodipino o hidroclorotiazida).")
        }
        return reasons
    }

    // MARK: - Seguimiento
    // FUENTE: OT PSCV 2017, "Fase de seguimiento paciente compensado" (p.18):
    //   - RCV alto:     control cada 3 meses.
    //   - RCV moderado: control cada 6 meses.
    //   - RCV bajo:     control cada 6-12 meses.
    // Suministro de medicación para 3 meses (tabla "Personas con HTA compensadas").

    private func followUpText(riskResult: RiskResult) -> String {
        switch riskResult.category {
        case .alto:
            return "RCV alto: seguimiento mínimo cada 3 meses. Suministro de medicación para 3 meses."
        case .moderado:
            return "RCV moderado: seguimiento mínimo cada 6 meses. Suministro de medicación para 3 meses."
        case .bajo:
            return "RCV bajo: seguimiento cada 6-12 meses. Suministro de medicación para 3 meses."
        case .none:
            return "RCV no estratificado: defina el seguimiento según el nivel de riesgo. Suministro de medicación para 3 meses."
        }
    }
}
