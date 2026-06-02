import Foundation

// MARK: - Conducta clínica estructurada por módulo

struct ClinicalConduct {
    let riskResult: RiskResult

    // Módulo 1 — Riesgo CV
    let lifestyleRecommendations: [String]
    let followUpRecommendation: String

    // Módulo 2 — HTA (Vía Clínica HTA MINSAL)
    let htaConduct: HTAConduct?

    // Módulo 3 — DM2 (Vía Clínica DM2 MINSAL)
    let diabetesConduct: DiabetesConduct?

    // Módulo 4 — ERC (Vía Clínica ERC MINSAL)
    let ckdConduct: CKDConduct?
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

// MARK: - Conducta DM2
// FUENTE: Vía Clínica de Diabetes Mellitus tipo 2 para la APS — MINSAL / HEARTS-D.

struct DiabetesConduct {
    let applies: Bool
    let exclusionReasons: [String]

    let column: String                // "Columna A/B/C" + descripción del escenario
    let comorbidityProfile: String?   // Sub-columna B (IAM/IC o banda VFGe de ERC)
    let hba1cTargetNote: String       // Meta individualizada de HbA1c

    let cvProtection: [String]        // AAS / Atorvastatina / ARA II concomitantes desde paso 1
    let steps: [TreatmentStep]        // Algoritmo escalonado (reevaluar cada 3 meses)

    let monitoring: [String]
    let referralImmediate: [String]
    let referralSpecialist: [String]
    let vaccinations: [String]
    let lifestyle: [String]
    let notes: [String]
}

// MARK: - Conducta ERC
// FUENTE: Vía Clínica de Enfermedad Renal Crónica (ERC) — MINSAL / HEARTS / GES.

struct CKDConduct {
    let isCKD: Bool                   // VFGe<60 o RAC≥30 (persistente ≥3 meses)
    let stageVFG: String              // G1–G5
    let stageRAC: String              // A1–A3
    let progressionRisk: String       // Nivel de riesgo de progresión (KDIGO)
    let progressionColorName: String

    let goals: [String]               // Metas (PA, albuminuria, LDL, HbA1c)
    let baseTreatment: String         // Losartán 50 + Atorvastatina 40
    let comorbidityTreatment: [String]// HTA / DM / ECV
    let followUp: String              // Según riesgo de progresión

    let referralSpecialist: [String]
    let referralImmediate: [String]
    let vaccinations: [String]
    let lifestyle: [String]
    let notes: [String]
}

/// Un escalón genérico de un algoritmo escalonado (DM2).
struct TreatmentStep: Identifiable {
    let id = UUID()
    let number: Int
    let regimen: String
    let detail: String
}
