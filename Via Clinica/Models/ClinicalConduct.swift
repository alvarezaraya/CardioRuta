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
// FUENTE: Vía Clínica de Hipertensión Arterial — MINSAL / HEARTS Chile.
//         (Infografía "Para personal de salud"; RCV según OT PSCV 2017.)

struct HTAConduct {
    /// false si el paciente cae en algún criterio "NO APLICA" de la vía clínica.
    let applies: Bool
    let exclusionReasons: [String]

    let treatmentThreshold: String    // Umbral de inicio de tratamiento farmacológico
    let patientGroup: String          // "Solo HTA" / "HTA + DM o ERC" / "HTA + ECV conocida"
    let bpTarget: String              // Meta de PA del grupo

    let aspirinIndicated: Bool        // AAS 100 mg/día (solo en ECV conocida)
    let statinRecommendation: String? // Intensidad + fármaco de la tabla

    let steps: [HTATreatmentStep]     // Algoritmo escalonado fijo (4 pasos)
    let referralNote: String          // Conducta tras paso 4 fuera de meta

    let followUp: String              // Frecuencia de seguimiento según RCV
    let lifestyle: [String]           // MEV
    let vaccinations: [String]
    let notes: [String]
}

/// Un escalón del algoritmo farmacológico de la vía clínica HTA.
struct HTATreatmentStep: Identifiable {
    let id = UUID()
    let number: Int
    let regimen: String               // Ej. "Losartán 50 mg/día + Amlodipino 5 mg/día"
    let detail: String                // Ej. "Reevaluar en 1 mes; si fuera de meta, escalar"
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
