import Foundation

// MARK: - Modelo de entrada del paciente
//
// Datos clínicos para las tres vías clínicas (HTA, DM2, ERC) y la estratificación de RCV.
// No se persiste entre sesiones (diseño offline, sin datos identificables).
// Cada campo está etiquetado por la vía o el paso que lo consume.

struct Patient {

    // MARK: Demográficos y presión arterial
    var age: Int = 50
    var sbp: Int = 130                // PAS mmHg
    var dbp: Int? = nil               // PAD mmHg

    // MARK: Pesquisa prioritaria de RCV — riesgo alto automático
    var hasDiabetes: Bool = false            // DM2 (Vía Clínica DM2: riesgo alto/muy alto)
    var hasEstablishedCVD: Bool = false      // IAM, AVC, revascularización, EAP, etc.
    var hasAcuteMI: Bool = false             // IAM agudo/subagudo activo — excluye el protocolo escalonado HTA; antecedente de IAM → hasEstablishedCVD
    var hasHeartFailure: Bool = false        // IC — también excluye de la vía HTA
    var hasDM2WithOrganDamage: Bool = false  // DM2 + nefropatía, retinopatía, neuropatía clínica
    var hasAdvancedCKD: Bool = false         // ERC avanzada (VFGe <45) o albuminuria A3 (>300)
    var isRefractoryHTN: Bool = false        // HTA refractaria: PA ≥140/90 con ≥3 fármacos incl. diurético en dosis máx. // FUENTE: OT PSCV 2017, Anexo 9
    var ldlMgDL: Double? = nil               // Colesterol LDL mg/dL — >190 → riesgo alto automático // FUENTE: OT PSCV 2017, Anexo 9

    /// RCV estratificado manualmente (calculadora HEARTS / OT PSCV) cuando NO hay
    /// condición de riesgo alto automático.
    var manualRiskCategory: RiskCategory? = nil

    // MARK: Función renal (estadiaje ERC y umbral HTA)
    var eGFR: Double? = nil           // VFGe mL/min/1.73m²
    var racMgG: Int? = nil            // Razón albúmina/creatinina (mg/g) — estadios A1/A2/A3
    var hasEstablishedCKD: Bool = false // ERC confirmada (cualquier etapa)
    var hasAlbuminuria: Bool = false  // Albuminuria ≥30 mg/g → umbral de inicio HTA PAS ≥130

    // MARK: Criterios de exclusión de la Vía Clínica HTA ("NO APLICA A:")
    var isPregnantOrChildbearing: Bool = false   // Mujer en edad fértil o embarazada
    var hasSevereHepaticImpairment: Bool = false // Insuficiencia hepática grave (excluye DM2/HTA)
    var allergyToProtocolDrugs: Bool = false     // Alergia a losartán/amlodipino/HCT

    // MARK: Módulo DM2
    var hba1c: Double? = nil          // % (>10% → columna C)
    var hasWeightLossOrSymptoms: Bool = false // Baja de peso no intencionada y/o síntomas → columna C
}
