import Foundation

// MARK: - Módulo DM2 — Vía Clínica de Diabetes Mellitus tipo 2 para la APS (MINSAL / HEARTS-D)
//
// FUENTE: Infografía oficial "Vía Clínica de Diabetes Mellitus tipo 2 para la Atención
//         Primaria de Salud", Ministerio de Salud de Chile / HEARTS-D.
//
// Todo el contenido está transcrito desde ese documento. Fármacos exactos de la vía:
// Metformina (MET), iSGLT2, IDPP4 (Vildagliptina), Insulina Basal, Atorvastatina (ATV),
// AAS y ARA II (Losartán). No se incorpora ningún fármaco ni meta fuera de la vía chilena.

final class DiabetesModule {

    static let shared = DiabetesModule()
    private init() {}

    // MARK: - Columna / escenario clínico

    private enum Column {
        case a   // Asintomática, SIN baja de peso, HbA1c <10%, SIN comorbilidad cardio-renal
        case b   // Asintomática, SIN baja de peso, HbA1c <10%, CON comorbilidad cardio-renal
        case c   // Sintomática CON baja de peso y/o HbA1c >10%
    }

    // Sub-perfil de la columna B (definido por comorbilidad cardio-renal)
    private enum ComorbidityProfile {
        case miOrHF              // Antecedente de IAM o IC estadio C
        case ercAlbuminuria      // ERC por albuminuria (RAC≥30) con VFGe ≥60 preservado
        case erc45_59            // ERC VFGe 45-59
        case erc30_44            // ERC VFGe 30-44
        case erc20_29            // ERC VFGe 20-29
        case ercUnder20          // ERC VFGe <20
        case ercUnspecified      // ERC sin VFGe ingresada

        var label: String {
            switch self {
            case .miOrHF:         return "Antecedente de IAM o IC (estadio C)"
            case .ercAlbuminuria: return "ERC por albuminuria (VFGe ≥60 mL/min)"
            case .erc45_59:       return "ERC · VFGe 45-59 mL/min"
            case .erc30_44:       return "ERC · VFGe 30-44 mL/min"
            case .erc20_29:       return "ERC · VFGe 20-29 mL/min"
            case .ercUnder20:     return "ERC · VFGe <20 mL/min"
            case .ercUnspecified: return "ERC · VFGe no especificada (ingrese eGFR)"
            }
        }
    }

    // MARK: - Evaluación principal

    func evaluate(patient: Patient) -> DiabetesConduct? {
        guard patient.hasDiabetes else { return nil }

        let exclusions = exclusionReasons(patient: patient)
        let applies = exclusions.isEmpty

        let column = determineColumn(patient: patient)
        let profile = column == .b ? comorbidityProfile(patient: patient) : nil

        let steps = treatmentSteps(column: column, profile: profile, patient: patient)
        let cvProtection = cvProtectionLines(column: column, profile: profile)

        var notes: [String] = [
            vildagliptinaNote(patient: patient),
            "ARA II = Losartán 50-100 mg, según diagnóstico de HTA (Vía Clínica ERC/HTA).",
            "Dosis de Atorvastatina según estratificación de riesgo CV (alto o muy alto).",
            "Reevaluar cada 3 meses entre pasos. Si alcanza compensación metabólica, continúe según columna A (sin comorbilidad) o B (con comorbilidad).",
            "No solicitar insulinemia ni HOMA.",
            "Esta aplicación no reemplaza el juicio clínico."
        ]
        if !applies {
            notes.insert("⚠️ Este protocolo NO aplica a este paciente (ver criterios). Manejo según corresponda o derivar.", at: 0)
        }

        return DiabetesConduct(
            applies: applies,
            exclusionReasons: exclusions,
            column: columnLabel(column),
            comorbidityProfile: profile?.label,
            hba1cTargetNote: "Meta individualizada de HbA1c (definir con el equipo de salud según el paciente y criterios de fragilidad). El umbral de HbA1c >10% define la columna C (sintomática / con baja de peso).",
            cvProtection: cvProtection,
            steps: steps,
            monitoring: monitoring,
            referralImmediate: referralImmediate,
            referralSpecialist: referralSpecialist,
            vaccinations: vaccinations,
            lifestyle: lifestyle,
            notes: notes
        )
    }

    // MARK: - Determinación de columna

    private func determineColumn(patient: Patient) -> Column {
        // Columna C: sintomática CON baja de peso y/o HbA1c > 10%
        if patient.hasWeightLossOrSymptoms || (patient.hba1c ?? 0) > 10 {
            return .c
        }
        // Columna B: asintomática, HbA1c <10%, CON comorbilidad cardio-renal
        if hasCardioRenalComorbidity(patient) {
            return .b
        }
        // Columna A: sin comorbilidad cardio-renal
        return .a
    }

    private func hasCardioRenalComorbidity(_ patient: Patient) -> Bool {
        if patient.hasAcuteMI || patient.hasHeartFailure { return true }
        if patient.hasConfirmedCKD { return true }   // VFGe<60 o RAC≥30
        return false
    }

    private func comorbidityProfile(patient: Patient) -> ComorbidityProfile {
        // IAM o IC tiene su propia columna (incluye AAS)
        if patient.hasAcuteMI || patient.hasHeartFailure { return .miOrHF }
        guard let egfr = patient.eGFR else { return .ercUnspecified }
        switch egfr {
        // VFGe ≥60 preservado: está en columna B por albuminuria (RAC≥30), no por banda de VFGe.
        // La vía no tiene una sub-columna propia; el régimen es el mismo de VFGe preservado
        // (MET + iSGLT2 a dosis plena), pero se etiqueta como "ERC por albuminuria".
        case 60...:   return .ercAlbuminuria
        case 45..<60: return .erc45_59
        case 30..<45: return .erc30_44
        case 20..<30: return .erc20_29
        default:      return .ercUnder20   // VFGe <20
        }
    }

    private func columnLabel(_ column: Column) -> String {
        switch column {
        case .a: return "Columna A — DM2 asintomática, sin baja de peso, HbA1c <10%, sin comorbilidad cardio-renal"
        case .b: return "Columna B — DM2 asintomática, sin baja de peso, HbA1c <10%, con comorbilidad cardio-renal"
        case .c: return "Columna C — DM2 sintomática, con baja de peso y/o HbA1c >10%"
        }
    }

    // MARK: - Algoritmo escalonado por columna
    // FUENTE: Sección C de la infografía DM2.

    private func treatmentSteps(column: Column, profile: ComorbidityProfile?, patient: Patient) -> [TreatmentStep] {
        // Dosis de Vildagliptina ya ajustada al VFGe del paciente (ver vildagliptinaDose).
        let vilda = vildagliptinaDose(patient: patient)
        switch column {
        case .a:
            return [
                TreatmentStep(number: 1, regimen: "Metformina (MET)", detail: "Junto a Atorvastatina (ver protección CV)."),
                TreatmentStep(number: 2, regimen: "MET + IDPP4 (\(vilda))", detail: "Si no logra meta individualizada de HbA1c."),
                TreatmentStep(number: 3, regimen: "Iniciar Insulina Basal", detail: "Dosis máxima 0,5 UI/kg/día. Si no logra meta."),
                TreatmentStep(number: 4, regimen: "Derivación a Unidad de Diabetes Hospitalaria", detail: "Si no logra meta individualizada de HbA1c.")
            ]

        case .b:
            let step1 = step1RegimenB(profile: profile ?? .ercUnspecified, vilda: vilda)
            return [
                TreatmentStep(number: 1, regimen: step1, detail: "Junto a protección CV (ver abajo)."),
                TreatmentStep(number: 2, regimen: "Agregar IDPP4 (\(vilda))", detail: "Si no logra meta individualizada de HbA1c."),
                TreatmentStep(number: 3, regimen: "Iniciar Insulina Basal", detail: "Dosis máxima 0,5 UI/kg/día. Si no logra meta."),
                TreatmentStep(number: 4, regimen: "Derivación a Unidad de Diabetes Hospitalaria", detail: "Si no logra meta individualizada de HbA1c.")
            ]

        case .c:
            return [
                TreatmentStep(number: 1, regimen: "Insulina Basal + Metformina (MET)", detail: "Junto a Atorvastatina 40 mg."),
                TreatmentStep(number: 2, regimen: "Agregar IDPP4 (\(vilda))", detail: "Si no logra meta individualizada de HbA1c."),
                TreatmentStep(number: 3, regimen: "Titular Insulina Basal", detail: "Dosis máxima 0,5 UI/kg/día. Si no logra meta."),
                TreatmentStep(number: 4, regimen: "Derivación a Unidad de Diabetes Hospitalaria", detail: "Si no logra meta individualizada de HbA1c.")
            ]
        }
    }

    private func step1RegimenB(profile: ComorbidityProfile, vilda: String) -> String {
        switch profile {
        case .miOrHF:         return "MET + iSGLT2"
        case .ercAlbuminuria: return "MET + iSGLT2"   // VFGe ≥60 preservado → dosis plena
        case .erc45_59:       return "MET + iSGLT2"
        case .erc30_44:       return "MET ½ dosis + iSGLT2"
        case .erc20_29:       return "iSGLT2 + IDPP4 (\(vilda))"
        case .ercUnder20:     return "IDPP4 (\(vilda))"
        case .ercUnspecified: return "MET + iSGLT2 (ajustar según VFGe — ingrese eGFR)"
        }
    }

    // MARK: - Ajuste de dosis de Vildagliptina por VFGe
    // FUENTE: pie de la Sección C de la infografía DM2:
    //   "IDPP4 = Vildagliptina 50 mg c/12. Con VFGe <50, bajar a 50 mg/día."
    // La recomendación se ajusta al VFGe del propio paciente (no es solo una nota genérica).

    private func vildagliptinaDose(patient: Patient) -> String {
        if let egfr = patient.eGFR, egfr < 50 {
            return "Vildagliptina 50 mg/día"   // dosis reducida por VFGe <50
        }
        return "Vildagliptina 50 mg c/12 h"     // dosis plena (VFGe ≥50 o no ingresado)
    }

    private func vildagliptinaNote(patient: Patient) -> String {
        if let egfr = patient.eGFR, egfr < 50 {
            return "IDPP4 = Vildagliptina 50 mg/día — dosis reducida por VFGe \(Int(egfr)) (<50 mL/min)."
        }
        if patient.eGFR == nil {
            return "IDPP4 = Vildagliptina 50 mg c/12 h. Con VFGe <50 mL/min, bajar a 50 mg/día (ingrese VFGe para aplicar el ajuste)."
        }
        return "IDPP4 = Vildagliptina 50 mg c/12 h (VFGe ≥50 mL/min)."
    }

    // MARK: - Protección cardiovascular concomitante (desde paso 1)
    // FUENTE: fila de coadyuvantes de la tabla (ATV, AAS, ARA II).

    private func cvProtectionLines(column: Column, profile: ComorbidityProfile?) -> [String] {
        switch column {
        case .a:
            return ["Atorvastatina 20-40 mg/día (según estratificación de riesgo CV)."]
        case .b:
            if profile == .miOrHF {
                return [
                    "AAS 100 mg/día.",
                    "Atorvastatina 40-80 mg/día.",
                    "ARA II (Losartán 50-100 mg, según diagnóstico de HTA)."
                ]
            }
            return [
                "Atorvastatina 40-80 mg/día.",
                "ARA II (Losartán 50-100 mg, según diagnóstico de HTA)."
            ]
        case .c:
            return ["Atorvastatina 40 mg/día."]
        }
    }

    // MARK: - Criterios "NO APLICA A:"
    // FUENTE: recuadro inferior derecho de la infografía DM2.

    private func exclusionReasons(patient: Patient) -> [String] {
        var reasons: [String] = []
        if patient.age < 18 {
            reasons.append("Persona menor de 18 años.")
        }
        if patient.hasSevereHepaticImpairment {
            reasons.append("Enfermedad hepática avanzada.")
        }
        if patient.isPregnantOrChildbearing {
            reasons.append("Embarazada (o sospecha de diabetes gestacional).")
        }
        return reasons
    }

    // MARK: - Seguimiento (Sección D)

    private let monitoring: [String] = [
        "Si cumple meta individualizada: 3 controles anuales (cada 4 meses): uno con nutricionista, uno con enfermería y uno con médico.",
        "Si no cumple meta: control con médico para ajuste de fármacos hasta lograr la meta; asociar control por enfermería y/o nutrición.",
        "Control semestral: HbA1c, glicemia de ayunas, hematocrito y hemoglobina, perfil lipídico, creatinina plasmática y RAC.",
        "Control anual: transaminasas y ECG.",
        "Tamizaje de pie según riesgo. Fondo de ojo: sin retinopatía diabética, cada 2 años.",
        "Las personas derivadas NO deben dejar sus controles en APS (manejo conjunto)."
    ]

    private let referralImmediate: [String] = [
        "Sospecha de complicación aguda de DM (cetoacidosis y/o síndrome hiperosmolar).",
        "Hipoglicemia severa (nivel 3).",
        "Pie diabético complicado o con isquemia aguda.",
        "Deshidratación severa o vómitos incoercibles.",
        "Potasio ≥6 mEq/L.",
        "Sospecha de ACV o IAM."
    ]

    private let referralSpecialist: [String] = [
        "Necesidad de iniciar tratamiento insulínico intensificado (régimen basal-bolo).",
        "Sospecha de hipoglicemias a repetición.",
        "Enfermedad renal avanzada y hepática avanzada.",
        "Sospecha de otros tipos específicos de DM o en personas <30 años.",
        "Personas adherentes al protocolo farmacológico y nutricional que no alcanzan meta individualizada."
    ]

    private let vaccinations: [String] = [
        "Influenza.",
        "Neumococo (65 años y más).",
        "COVID-19 (de acuerdo con definición MINSAL)."
    ]

    private let lifestyle: [String] = [
        "Educación y herramientas para el automanejo en DM2.",
        "Mantener una alimentación saludable.",
        "Mantener un peso adecuado.",
        "Realizar al menos 30 minutos de actividad física diaria.",
        "Autocuidado del pie y uso de calzado adecuado.",
        "Cuidado bucal.",
        "Eliminar el consumo de alcohol y tabaco."
    ]
}
