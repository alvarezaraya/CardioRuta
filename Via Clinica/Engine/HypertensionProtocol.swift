import Foundation

// MARK: - Módulo HTA — Algoritmo HEARTS-Chile
// FUENTE: Protocolo HEARTS-Chile "Tratamiento de la Hipertensión para personas de 15 años y más"
//         ORD. 3983 del 07-oct-2021 (MINSAL/OPS); Vía Clínica HTA MINSAL actualizada.
// ⚠️  Dosis y combinaciones deben verificarse celda por celda desde el documento fuente
//     antes de usarse clínicamente.

final class HypertensionProtocol {

    static let shared = HypertensionProtocol()
    private init() {}

    // MARK: - Evaluación principal

    func evaluate(patient: Patient, riskResult: RiskResult) -> HTAConduct? {
        guard let sbp = optionalSBP(patient), sbp >= 130 else { return nil }

        let step = determineStep(patient: patient, sbp: sbp)
        let drugs = recommendedDrugs(step: step, patient: patient)
        let target = bpTarget(patient: patient, riskResult: riskResult)
        let (referral, referralReason) = referralNeeded(patient: patient, sbp: sbp)

        var notes: [String] = []
        if patient.hasDiabetes || patient.hasProteinuria || patient.hasAdvancedCKD {
            notes.append("Preferir IECA o ARA-II como primera línea (nefroprotección en DM2/ERC/proteinuria).")
        }
        if patient.hasHeartFailure {
            notes.append("IC con FEr: IECA o ARA-II + betabloqueador + espironolactona — según tolerancia.")
        }
        if let egfr = patient.eGFR {
            if egfr < 30 {
                notes.append("eGFR <30: evitar IECA/ARA-II en combinación con AINE. Vigilar K⁺ y creatinina al iniciar/titular.")
            }
            if egfr < 45 {
                notes.append("eGFR <45 (ERC ≥3b): ajustar dosis de fármacos renalmente eliminados. Ver Vía Clínica ERC MINSAL.")
            }
        }

        return HTAConduct(
            bpTarget: target,
            currentStep: step,
            recommendedDrugs: drugs,
            referralIndicated: referral,
            referralReason: referralReason,
            notes: notes
        )
    }

    // MARK: - Determinación de paso terapéutico

    private func determineStep(patient: Patient, sbp: Int) -> Int {
        // Paso 1: HTA estadio 1 sin tratamiento previo OR en meta con monoterapia
        // Paso 2: No en meta con monoterapia
        // Paso 3: No en meta con doble terapia
        // Paso 4: HTA resistente — referir
        // [SIMPLIFICACIÓN: paso basado en PAS. El clínico ajusta según respuesta.]
        switch sbp {
        case 130..<140: return 1
        case 140..<160: return patient.currentMedications.isEmpty ? 1 : 2
        case 160..<180: return patient.currentMedications.count < 2 ? 2 : 3
        default:        return patient.currentMedications.count < 3 ? 3 : 4
        }
    }

    // MARK: - Fármacos recomendados por paso
    // FUENTE: Protocolo HEARTS-Chile; Vía Clínica HTA MINSAL.
    // [CONFIRMAR dosis exactas en documento fuente — ver PLAN §2]

    private func recommendedDrugs(step: Int, patient: Patient) -> [DrugRecommendation] {
        let preferACEorARB = patient.hasDiabetes || patient.hasProteinuria || patient.hasAdvancedCKD
        let preferBetaBlocker = patient.hasHeartFailure

        switch step {
        case 1:
            if preferACEorARB {
                return [
                    DrugRecommendation(drugName: "Enalapril", doseRange: "5–10 mg", frequency: "1 vez al día", notes: "Primera línea en DM2/ERC/proteinuria. Vigilar K⁺ y creatinina.", isPreferred: true),
                    DrugRecommendation(drugName: "Losartán", doseRange: "25–50 mg", frequency: "1 vez al día", notes: "Alternativa a IECA si tos o intolerancia.", isPreferred: false)
                ]
            } else if preferBetaBlocker {
                return [
                    DrugRecommendation(drugName: "Carvedilol", doseRange: "3,125–6,25 mg", frequency: "2 veces al día", notes: "IC con FEr; titular según tolerancia.", isPreferred: true),
                    DrugRecommendation(drugName: "Bisoprolol", doseRange: "2,5–5 mg", frequency: "1 vez al día", notes: "Alternativa en IC con FEr.", isPreferred: false)
                ]
            } else {
                return [
                    DrugRecommendation(drugName: "Amlodipino", doseRange: "5 mg", frequency: "1 vez al día", notes: "Primera línea HEARTS-Chile en HTA sin comorbilidad específica.", isPreferred: true),
                    DrugRecommendation(drugName: "Clortalidona", doseRange: "12,5 mg", frequency: "1 vez al día", notes: "Diurético tiazídico de preferencia sobre hidroclorotiazida.", isPreferred: false),
                    DrugRecommendation(drugName: "Indapamida", doseRange: "1,25 mg", frequency: "1 vez al día", notes: "Alternativa tiazídica; menor impacto metabólico.", isPreferred: false)
                ]
            }

        case 2:
            return [
                DrugRecommendation(drugName: "IECA/ARA-II + Amlodipino", doseRange: "Dosis bajas de cada uno", frequency: "1 vez al día", notes: "Combinación preferida paso 2. Idealmente en comprimido único.", isPreferred: true),
                DrugRecommendation(drugName: "IECA/ARA-II + Clortalidona", doseRange: "Dosis bajas de cada uno", frequency: "1 vez al día", notes: "Alternativa si CCB no tolerado.", isPreferred: false),
                DrugRecommendation(drugName: "Amlodipino + Clortalidona", doseRange: "Dosis bajas de cada uno", frequency: "1 vez al día", notes: "Si IECA/ARA-II contraindicado.", isPreferred: false)
            ]

        case 3:
            return [
                DrugRecommendation(drugName: "IECA/ARA-II + Amlodipino + Clortalidona", doseRange: "Titulación individualizada", frequency: "1 vez al día", notes: "Triple terapia estándar. Confirmar adherencia antes de escalar.", isPreferred: true)
            ]

        default: // Paso 4 — HTA resistente
            return [
                DrugRecommendation(drugName: "Espironolactona", doseRange: "12,5–25 mg", frequency: "1 vez al día", notes: "Cuarto fármaco en HTA resistente. Derivar a especialista.", isPreferred: true),
                DrugRecommendation(drugName: "Doxazosina", doseRange: "2–4 mg", frequency: "1 vez al día", notes: "Alternativa alfabloqueador.", isPreferred: false)
            ]
        }
    }

    // MARK: - Meta de PA
    // FUENTE: HEARTS-Chile / Vía Clínica HTA MINSAL; [CONFIRMAR metas específicas en fuente]

    private func bpTarget(patient: Patient, riskResult: RiskResult) -> String {
        if patient.hasDiabetes || riskResult.category >= .alto {
            return "<130/80 mmHg"
        }
        if patient.age >= 80 {
            return "<140/80 mmHg (meta laxa en ≥80 años; individualizar)"
        }
        return "<130/80 mmHg"
    }

    // MARK: - Criterios de derivación
    // FUENTE: Vía Clínica HTA MINSAL actualizada; Vía Clínica ERC MINSAL.

    private func referralNeeded(patient: Patient, sbp: Int) -> (Bool, String?) {
        if sbp >= 180 {
            return (true, "HTA severa (PAS ≥180 mmHg): descartar urgencia/emergencia hipertensiva. Derivar si no responde.")
        }
        if patient.hasAdvancedCKD {
            return (true, "ERC avanzada (eGFR <45 o A3): derivar a nefrología. Ver Vía Clínica ERC MINSAL.")
        }
        if let egfr = patient.eGFR, egfr < 30 {
            return (true, "eGFR <30 mL/min/1.73m²: derivar a nefrología — Vía Clínica ERC MINSAL.")
        }
        if patient.currentMedications.count >= 3 && sbp >= 140 {
            return (true, "HTA resistente (≥3 fármacos en dosis óptimas y no en meta): derivar a especialista.")
        }
        return (false, nil)
    }

    private func optionalSBP(_ patient: Patient) -> Int? {
        patient.sbp > 0 ? patient.sbp : nil
    }
}
