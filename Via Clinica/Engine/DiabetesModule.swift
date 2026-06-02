import Foundation

// MARK: - Módulo DM2
// FUENTE: Vía Clínica DM2 MINSAL (actualizada con SGLT2i/GLP-1 RA);
//         Vía Clínica ERC MINSAL (ajustes farmacológicos por eGFR);
//         OT PSCV MINSAL — metas de HbA1c individualizadas.
// ⚠️  Dosis y fármacos disponibles en formulario FONASA/PSCV deben confirmarse en fuente.

final class DiabetesModule {

    static let shared = DiabetesModule()
    private init() {}

    func evaluate(patient: Patient, riskResult: RiskResult) -> DiabetesConduct? {
        guard patient.hasDiabetes else { return nil }

        let hba1cTarget = determineHbA1cTarget(patient: patient)
        let step = determineAlgorithmStep(patient: patient)
        let drugs = recommendedDrugs(step: step, patient: patient, riskResult: riskResult)
        let ckdNotes = ckdConsiderations(patient: patient)

        var monitoring: [String] = [
            "Control de HbA1c cada 3 meses hasta meta, luego cada 6 meses.",
            "PA, microalbuminuria/proteinuria, creatinina y eGFR al menos 1 vez/año.",
            "Fondo de ojo anual si hay retinopatía o DM2 >5 años."
        ]

        return DiabetesConduct(
            hba1cTarget: hba1cTarget,
            algorithmStep: step,
            recommendedDrugs: drugs,
            monitoringRecommendations: monitoring,
            ckdConsiderations: ckdNotes,
            notes: []
        )
    }

    // MARK: - Meta de HbA1c
    // FUENTE: Vía Clínica DM2 MINSAL; OT PSCV MINSAL. [CONFIRMAR en fuente]

    private func determineHbA1cTarget(patient: Patient) -> String {
        if patient.isFragile && patient.age >= 75 {
            return "<8,0% (adulto mayor frágil o expectativa de vida limitada)"
        }
        if patient.hasHypoglycemiaRisk {
            return "<8,0% (riesgo de hipoglucemia: meta laxa para seguridad)"
        }
        if patient.hasEstablishedCVD || patient.hasAdvancedCKD {
            return "<7,0% con individualización (CVD establecida o ERC: evitar hipoglucemia)"
        }
        return "<7,0% (meta estándar PSCV/Vía Clínica DM2 MINSAL)"
    }

    // MARK: - Paso del algoritmo

    private func determineAlgorithmStep(patient: Patient) -> Int {
        // Simplificado: el clínico selecciona el paso según tratamiento actual.
        // Paso 1: Sin tratamiento / solo MEV
        // Paso 2: Metformina ± 1 agente
        // Paso 3: Doble o triple terapia oral
        // Paso 4: Insulina indicada
        return patient.currentMedications.isEmpty ? 1 : min(patient.currentMedications.count + 1, 4)
    }

    // MARK: - Fármacos recomendados
    // FUENTE: Vía Clínica DM2 MINSAL (incorpora SGLT2i y GLP-1 RA para beneficio cardiorrenal);
    //         Vía Clínica ERC MINSAL (ajuste por eGFR).
    // [CONFIRMAR disponibilidad en formulario FONASA/PSCV y dosis en fuente primaria]

    private func recommendedDrugs(step: Int, patient: Patient, riskResult: RiskResult) -> [DrugRecommendation] {
        let hasCardiorenalIndication = patient.hasEstablishedCVD || patient.hasHeartFailure || patient.hasAdvancedCKD || riskResult.category >= .alto

        // eGFR para contraindicaciones
        let egfr = patient.eGFR

        var result: [DrugRecommendation] = []

        switch step {
        case 1:
            result.append(DrugRecommendation(
                drugName: "Metformina",
                doseRange: "500–2000 mg",
                frequency: "Con alimentos, dividido en 2-3 tomas",
                notes: egfr != nil && egfr! < 30
                    ? "⚠️ Contraindicada si eGFR <30 mL/min/1.73m²"
                    : egfr != nil && egfr! < 45
                    ? "Reducir dosis a 500–1000 mg/día si eGFR 30-45 (Vía Clínica ERC)"
                    : "Primera línea universal si tolerada y eGFR ≥30.",
                isPreferred: true
            ))

        case 2:
            result.append(DrugRecommendation(
                drugName: "Metformina",
                doseRange: "1000–2000 mg",
                frequency: "Dividido en 2-3 tomas",
                notes: nil,
                isPreferred: true
            ))
            if hasCardiorenalIndication {
                result.append(contentsOf: sglt2iOptions(egfr: egfr))
            } else {
                result.append(DrugRecommendation(
                    drugName: "Sitagliptina",
                    doseRange: "100 mg (ajustar en ERC) [CONFIRMAR]",
                    frequency: "1 vez al día",
                    notes: "DPP4i: seguro en ERC, neutro en peso. Ajustar dosis si eGFR <45.",
                    isPreferred: false
                ))
            }

        case 3:
            result.append(DrugRecommendation(
                drugName: "Metformina + SGLT2i + DPP4i/GLP-1 RA",
                doseRange: "Individualizar",
                frequency: "Ver fármacos individuales",
                notes: hasCardiorenalIndication
                    ? "Priorizar SGLT2i (empagliflozina/dapagliflozina) por beneficio cardiorrenal — Vía Clínica DM2 y ERC MINSAL."
                    : nil,
                isPreferred: true
            ))
            result.append(contentsOf: sglt2iOptions(egfr: egfr))

        case 4:
            result.append(DrugRecommendation(
                drugName: "Insulina NPH",
                doseRange: "Iniciar 10 UI o 0,1-0,2 UI/kg",
                frequency: "Nocturna (bedtime)",
                notes: "Titular según glucemia ayunas. Mantener antidiabéticos orales si se tolera Metformina. [CONFIRMAR esquema en Vía Clínica DM2 MINSAL]",
                isPreferred: true
            ))

        default:
            break
        }

        return result
    }

    // MARK: - SGLT2i — beneficio cardiorrenal
    // FUENTE: Vía Clínica DM2 MINSAL; Vía Clínica ERC MINSAL.
    // Empagliflozina y dapagliflozina tienen indicación DM2+ERC/CVD/IC en Chile (FONASA).
    // [CONFIRMAR disponibilidad en formulario APS/CESFAM y dosis en fuente]

    private func sglt2iOptions(egfr: Double?) -> [DrugRecommendation] {
        var drugs: [DrugRecommendation] = []
        let egfrNote: String
        if let egfr = egfr, egfr < 45 {
            egfrNote = "⚠️ eGFR \(Int(egfr)): verificar indicación de SGLT2i en ERC ≥3b — Vía Clínica ERC MINSAL."
        } else if let egfr = egfr, egfr < 30 {
            egfrNote = "⚠️ eGFR <30: SGLT2i generalmente no indicado por eficacia reducida. Consultar Vía Clínica ERC."
        } else {
            egfrNote = "Beneficio CV/renal independiente del control glucémico (Vía Clínica DM2 y ERC MINSAL)."
        }

        drugs.append(DrugRecommendation(
            drugName: "Empagliflozina",
            doseRange: "10–25 mg [CONFIRMAR]",
            frequency: "1 vez al día",
            notes: egfrNote,
            isPreferred: true
        ))
        drugs.append(DrugRecommendation(
            drugName: "Dapagliflozina",
            doseRange: "10 mg [CONFIRMAR]",
            frequency: "1 vez al día",
            notes: "Indicada también en IC con FEr y ERC con/sin DM2 — Vía Clínica ERC MINSAL.",
            isPreferred: false
        ))
        return drugs
    }

    // MARK: - Consideraciones ERC
    // FUENTE: Vía Clínica ERC MINSAL.

    private func ckdConsiderations(patient: Patient) -> [String] {
        var notes: [String] = []
        guard let egfr = patient.eGFR else { return notes }

        if egfr < 60 {
            notes.append("eGFR <60 (ERC ≥3a): monitorizar creatinina, K⁺ y PA cada 3-6 meses.")
        }
        if egfr < 45 {
            notes.append("eGFR <45 (ERC ≥3b): derivar a nefrología según Vía Clínica ERC MINSAL.")
            notes.append("Ajustar o suspender Metformina según eGFR (suspender si eGFR <30).")
        }
        if egfr < 30 {
            notes.append("eGFR <30 (ERC estadio 4): evitar AINE, contrastes yodados, ajustar dosis de múltiples fármacos.")
            notes.append("Vigilar y manejar complicaciones: anemia, hiperfosfatemia, acidosis metabólica — Vía Clínica ERC MINSAL.")
        }
        if patient.hasAlbuminuria {
            notes.append("Albuminuria: optimizar IECA/ARA-II para nefroprotección. SGLT2i con beneficio adicional.")
        }
        return notes
    }
}
