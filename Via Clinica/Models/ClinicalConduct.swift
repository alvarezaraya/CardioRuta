import Foundation

// MARK: - Conducta clínica estructurada por módulo

struct ClinicalConduct {
    let riskResult: RiskResult

    // Módulo 1 — Riesgo CV
    let lifestyleRecommendations: [String]
    let followUpRecommendation: String

    // Módulo 2 — HTA
    let htaConduct: HTAConduct?

    // Módulo 3 — Dislipidemia
    let dyslipidemiaConduct: DyslipidemiaConduct?

    // Módulo 4 — DM2
    let diabetesConduct: DiabetesConduct?
}

// MARK: - Conducta HTA
// FUENTE: Protocolo HEARTS-Chile, ORD. 3983/2021; Vía Clínica HTA MINSAL actualizada.

struct HTAConduct {
    let bpTarget: String              // Ej. "<130/80 mmHg"
    let currentStep: Int              // Paso 1-4 del algoritmo escalonado
    let recommendedDrugs: [DrugRecommendation]
    let referralIndicated: Bool
    let referralReason: String?
    let notes: [String]
}

struct DrugRecommendation: Identifiable {
    let id = UUID()
    let drugName: String
    let doseRange: String
    let frequency: String
    let notes: String?
    let isPreferred: Bool
}

// MARK: - Conducta Dislipidemia
// FUENTE: Marco chileno GES + ESC/EAS 2025 (según decisión del autor).
// [REQUIERE DECISIÓN DEL AUTOR sobre qué marco adoptar — ver PLAN §3]

struct DyslipidemiaConduct {
    let ldlTarget: String             // Ej. "<70 mg/dL"
    let statinIntensity: StatinIntensity
    let recommendedStatin: String?
    let notes: [String]
}

enum StatinIntensity: String {
    case none = "Sin estatina indicada"
    case low = "Baja intensidad"
    case moderate = "Intensidad moderada"
    case high = "Alta intensidad"
}

// MARK: - Conducta DM2
// FUENTE: Vía Clínica DM2 MINSAL / OT PSCV actualizada; Vía Clínica ERC MINSAL.

struct DiabetesConduct {
    let hba1cTarget: String           // Ej. "<7%" o "<8% en adulto mayor frágil"
    let algorithmStep: Int
    let recommendedDrugs: [DrugRecommendation]
    let monitoringRecommendations: [String]
    let ckdConsiderations: [String]   // Ajustes por ERC — Vía Clínica ERC MINSAL
    let notes: [String]
}
