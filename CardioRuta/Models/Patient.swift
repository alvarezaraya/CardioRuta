import Foundation

// MARK: - Sexo biológico (para las tablas de Framingham-Chile, Anexo 9)
enum Sex { case male, female }

// MARK: - Modelo de entrada del paciente
//
// Datos clínicos para las tres vías clínicas (HTA, DM2, ERC) y la estratificación de RCV.
// No se persiste entre sesiones (diseño offline, sin datos identificables).
// Cada campo está etiquetado por la vía o el paso que lo consume.

struct Patient {

    // MARK: Demográficos
    var sex: Sex = .male              // Framingham (Anexo 9)
    var age: Int = 50
    var isSmoker: Bool = false        // Framingham (Anexo 9) — tabaquismo actual

    // MARK: Presión arterial
    var sbp: Int = 130                // PAS mmHg
    var dbp: Int? = nil               // PAD mmHg

    // MARK: Perfil lipídico (estimación de RCV por Framingham, Anexo 9)
    var totalCholesterol: Double? = nil   // Colesterol total mg/dL — requerido para estimar el RCV por tabla
    var hdlCholesterol: Double? = nil     // Col-HDL mg/dL (opcional) — <35 ×1,5 · ≥60 ×0,5 (Anexo 9)

    // MARK: Modificadores de categoría (Anexo 9, fase "Categorizar") — suben una categoría
    var prematureFamilyCVD: Bool = false  // ECV prematura en familiar 1° grado (H<55, M<65)
    var metabolicSyndrome: Bool = false   // Síndrome metabólico (≥3 criterios)

    // MARK: Pesquisa prioritaria de RCV — riesgo alto automático
    var hasDiabetes: Bool = false            // DM2 (Vía Clínica DM2: riesgo alto/muy alto)
    var hasEstablishedCVD: Bool = false      // IAM, AVC, revascularización, EAP, etc.
    var hasAcuteMI: Bool = false             // IAM agudo/subagudo activo — excluye el protocolo escalonado HTA; antecedente de IAM → hasEstablishedCVD
    var hasHeartFailure: Bool = false        // IC — también excluye de la vía HTA
    var isRefractoryHTN: Bool = false        // HTA refractaria: PA ≥140/90 con ≥3 fármacos incl. diurético en dosis máx. // FUENTE: OT PSCV 2017, Anexo 9
    var hasSevereDyslipidemia: Bool = false  // Col-LDL >190 mg/dL → riesgo alto automático // FUENTE: OT PSCV 2017, Anexo 9
    var hasAdvancedCKD: Bool = false         // "ERC confirmada" del cribado: VFGe < umbral por edad (<45 ≥65a / <60 <65a) o RAC ≥30 mg/g por ≥3 meses → riesgo alto automático
    // Nota: la ERC avanzada también se detecta con los valores precisos eGFR / racMgG.

    // MARK: Función renal (estadiaje ERC y umbral HTA)
    var eGFR: Double? = nil           // VFGe mL/min/1.73m²
    var racMgG: Int? = nil            // Razón albúmina/creatinina (mg/g) — A1<30 · A2 30-300 · A3 >300
    // ERC confirmada (VFGe<60 o RAC≥30) se deriva de estos valores: ver Patient.hasConfirmedCKD (Engine).

    // MARK: Criterios de exclusión de la Vía Clínica HTA ("NO APLICA A:")
    var isPregnantOrChildbearing: Bool = false   // Mujer en edad fértil o embarazada
    var hasSevereHepaticImpairment: Bool = false // Insuficiencia hepática grave (excluye DM2/HTA)
    var allergyToProtocolDrugs: Bool = false     // Alergia a losartán/amlodipino/HCT

    // MARK: Módulo DM2
    var hba1c: Double? = nil          // % (>10% → columna C)
    var hasWeightLossOrSymptoms: Bool = false // Baja de peso no intencionada y/o síntomas → columna C

    // MARK: Consenso 2026 (Paso 1: separa Muy Alto de Alto) — solo alimentan el modo Consenso 2026
    var hasHypertensionDx: Bool = false      // Diagnóstico de HTA — factor de riesgo mayor para la dislipidemia severa // FUENTE: Consenso 2026, Paso 1 (nota 3)
    var hasDMTargetOrganDamage: Bool = false // DM con daño a órgano blanco (retinopatía/neuropatía o riesgo de ulceración ≥ moderado) → DM de muy alto riesgo // FUENTE: Consenso 2026, Paso 1 (nota 5)
}
