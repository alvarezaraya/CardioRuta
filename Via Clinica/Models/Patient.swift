import Foundation

// MARK: - Enums de apoyo

enum Sex: String, CaseIterable, Identifiable {
    case male = "Masculino"
    case female = "Femenino"
    var id: String { rawValue }
}

// MARK: - Modelo de entrada del paciente

/// Datos clínicos necesarios para los cuatro módulos de la suite PSCV.
/// No se persiste entre sesiones (diseño offline, sin datos identificables).
struct Patient {

    // MARK: Variables para motor de riesgo CV (Módulo 1)
    var sex: Sex = .male
    var age: Int = 50
    var smoker: Bool = false
    var sbp: Int = 130                // PAS mmHg
    var totalCholesterolMgdL: Int? = nil  // nil → variante sin laboratorio

    // MARK: Variables clínicas adicionales

    var hasDiabetes: Bool = false     // DM2 (cualquier tipo relevante en PSCV)

    // Overrides de riesgo muy alto (aplican antes de consultar tabla OMS)
    var hasEstablishedCVD: Bool = false      // IAM, AVC, revascularización, etc.
    var hasDM2WithOrganDamage: Bool = false  // DM2 + nefropatía, retinopatía, neuropatía clínica
    var hasAdvancedCKD: Bool = false         // ERC estadio ≥3b (eGFR <45) O albuminuria A3

    // MARK: Variables para módulo HTA (Vía Clínica HTA MINSAL / HEARTS Chile)
    var dbp: Int? = nil               // PAD mmHg
    var hasAlbuminuria: Bool = false  // Albuminuria ≥30 mg/g → umbral de inicio PAS ≥130
    var hasEstablishedCKD: Bool = false // ERC (cualquier etapa) → meta <130/80 + estatina moderada
    var eGFR: Double? = nil           // mL/min/1.73m² — para detectar ERC etapa 4-5 (exclusión)

    // Criterios de exclusión de la Vía Clínica HTA ("NO APLICA A:")
    var isPregnantOrChildbearing: Bool = false  // Mujer en edad fértil o embarazada
    var hasHeartFailure: Bool = false           // IC — indicación perentoria (excluye de la vía)
    var hasRecentMI: Bool = false               // IAM — indicación perentoria (excluye de la vía)
    var hasSevereHepaticImpairment: Bool = false // Insuficiencia hepática grave
    var allergyToProtocolDrugs: Bool = false     // Alergia a losartán/amlodipino/HCT

    // MARK: Variables para módulo DM2 (Módulo 4)
    var hba1c: Double? = nil          // %
    var isFragile: Bool = false       // Adulto mayor frágil → meta HbA1c más laxa
    var hasHypoglycemiaRisk: Bool = false  // Riesgo de hipoglucemia

    // Medicamentos actuales (texto libre, para registro del clínico)
    var currentMedications: [String] = []
}
