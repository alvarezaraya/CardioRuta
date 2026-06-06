import Foundation

// MARK: - Módulo ERC — Vía Clínica de Enfermedad Renal Crónica (MINSAL / HEARTS / GES)
//
// FUENTE: Infografía oficial "Vía Clínica Enfermedad Renal Crónica (ERC) — Detección
//         temprana e intervención oportuna en APS", Ministerio de Salud de Chile.
//         https://redcronicas.minsal.cl/temas-de-salud/enfermedad-renal-cronica-2/
//
// Contenido transcrito desde el documento: estratificación VFGe×RAC (mapa KDIGO),
// metas, tratamiento base (Losartán 50 + Atorvastatina 40), seguimiento y derivación.

// ERC derivada de los valores precisos (sin flags aparte). Vive en la capa Engine para
// mantener `Patient` como dato puro (sin lógica clínica).
extension Patient {
    /// ERC confirmada: VFGe <60 mL/min/1,73m² y/o RAC ≥30 mg/g (≥3 meses), o bien marcada
    /// directamente en la pesquisa prioritaria ("ERC confirmada" → `hasAdvancedCKD`).
    /// FUENTE: Vía Clínica ERC.
    var hasConfirmedCKD: Bool {
        hasAdvancedCKD || (eGFR.map { $0 < 60 } ?? false) || (racMgG.map { $0 >= 30 } ?? false)
    }

    /// Umbral de VFGe para ERC avanzada (etapa 3+) según edad: <45 en ≥65 años, <60 en <65.
    /// FUENTE: mapa de progresión KDIGO (la celda G3a se divide por edad ≥65/<65).
    var advancedCKDThresholdEGFR: Double { age >= 65 ? 45 : 60 }

    /// Criterio de alto riesgo CV por ERC (OT PSCV 2017, Anexo 9): VFGe < umbral por edad
    /// (etapa 3b: <45), o albuminuria RAC ≥30 mg/g.
    var hasAdvancedCKDByValues: Bool {
        (eGFR.map { $0 < advancedCKDThresholdEGFR } ?? false) || (racMgG.map { $0 >= 30 } ?? false)
    }
}

final class CKDModule {

    static let shared = CKDModule()
    private init() {}

    // MARK: - Estadios

    private enum VFGStage {
        case g1, g2, g3a, g3b, g4, g5

        var label: String {
            switch self {
            case .g1:  return "G1 (VFGe ≥90 · normal o elevado)"
            case .g2:  return "G2 (VFGe 60-89 · ligeramente disminuido)"
            case .g3a: return "G3a (VFGe 45-59 · ligera a moderadamente disminuido)"
            case .g3b: return "G3b (VFGe 30-44 · moderada a gravemente disminuido)"
            case .g4:  return "G4 (VFGe 15-29 · gravemente disminuido)"
            case .g5:  return "G5 (VFGe <15 · fallo renal)"
            }
        }
    }

    private enum RACStage {
        case a1, a2, a3
        var label: String {
            switch self {
            case .a1: return "A1 (RAC <30 mg/g · normal o ligeramente elevada)"
            case .a2: return "A2 (RAC 30-300 mg/g · moderadamente elevada)"
            case .a3: return "A3 (RAC >300 mg/g · gravemente elevada)"
            }
        }
    }

    // Riesgo de progresión (mapa de calor KDIGO de la vía clínica)
    private enum ProgressionRisk: Int {
        case bajo = 0      // Verde — sin otros marcadores, no se considera ERC
        case moderado = 1  // Amarillo
        case alto = 2      // Naranja
        case muyAlto = 3   // Rosado
        case extremo = 4   // Rojo oscuro

        var label: String {
            switch self {
            case .bajo:     return "Bajo riesgo de progresión"
            case .moderado: return "Incremento moderado del riesgo de progresión"
            case .alto:     return "Alto riesgo de progresión"
            case .muyAlto:  return "Muy alto riesgo de progresión"
            case .extremo:  return "Extremadamente alto riesgo de progresión"
            }
        }
        var colorName: String {
            switch self {
            case .bajo:     return "Verde"
            case .moderado: return "Amarillo"
            case .alto:     return "Naranja"
            case .muyAlto:  return "Rosado"
            case .extremo:  return "Rojo oscuro"
            }
        }
    }

    // MARK: - Evaluación principal

    func evaluate(patient: Patient) -> CKDConduct? {
        // El módulo aplica cuando hay datos renales ingresados o cuando la pesquisa
        // prioritaria marcó "ERC confirmada" (aunque no se hayan ingresado VFGe/RAC).
        let hasRenalData = patient.eGFR != nil || patient.racMgG != nil || patient.hasAdvancedCKD
        guard hasRenalData else { return nil }

        let vfg = vfgStage(eGFR: patient.eGFR)
        let rac = racStage(racMgG: patient.racMgG)

        // Definición de ERC: VFGe <60 o RAC ≥30 (persistente ≥3 meses).
        let isCKD = patient.hasConfirmedCKD

        let risk = progressionRisk(vfg: vfg, rac: rac, age: patient.age)

        // Tratamiento por comorbilidad asociada
        var comorbidity: [String] = []
        if patient.hasEstablishedCVD || patient.hasAcuteMI {
            comorbidity.append("ECV establecida: Ácido acetilsalicílico 100 mg/día y Atorvastatina 80 mg/día.")
        }
        if patient.sbp >= 130 || (patient.dbp ?? 0) >= 80 || isCKD {
            comorbidity.append("HTA: tratamiento antihipertensivo según Vía Clínica HTA.")
        }
        if patient.hasDiabetes {
            comorbidity.append("DM: tratamiento hipoglicemiante según Vía Clínica DM2.")
        }

        var notes: [String] = [
            "ERC = VFGe <60 mL/min/1,73m² y/o RAC ≥30 mg/g, persistente ≥3 meses. Si se confirma, realizar NOTIFICACIÓN GES.",
            "Tratar en APS la ERC etapas 1-3. En etapas avanzadas, manejo conjunto APS + nivel secundario.",
            "Esta vía aplica a personas >18 años con DM2, HTA, ECV o antecedentes familiares de ERC."
        ]
        if !isCKD {
            notes.insert("Con los datos ingresados no se confirma ERC (VFGe ≥60 y RAC <30). Si no hay otros marcadores, no se considera ERC; repetir exámenes anualmente.", at: 0)
        }

        return CKDConduct(
            isCKD: isCKD,
            stageVFG: vfg?.label ?? "VFGe no ingresada",
            stageRAC: rac?.label ?? "RAC no ingresada",
            progressionRisk: risk?.label ?? "No determinable (faltan VFGe y/o RAC)",
            progressionColorName: risk?.colorName ?? "—",
            goals: goals,
            baseTreatment: "Toda persona con ERC confirmada: Losartán 50 mg/día + Atorvastatina 40 mg/día.",
            comorbidityTreatment: comorbidity,
            followUp: followUp(risk: risk),
            referralSpecialist: referralSpecialist,
            referralImmediate: referralImmediate,
            vaccinations: vaccinations,
            lifestyle: lifestyle,
            notes: notes
        )
    }

    // MARK: - Estadiaje

    private func vfgStage(eGFR: Double?) -> VFGStage? {
        guard let e = eGFR else { return nil }
        switch e {
        case 90...:     return .g1
        case 60..<90:   return .g2
        case 45..<60:   return .g3a
        case 30..<45:   return .g3b
        case 15..<30:   return .g4
        default:        return .g5
        }
    }

    private func racStage(racMgG: Int?) -> RACStage? {
        guard let r = racMgG else { return nil }
        switch r {
        case ..<30:    return .a1
        case 30...300: return .a2
        default:       return .a3
        }
    }

    // MARK: - Mapa de calor KDIGO de la vía clínica chilena
    // FUENTE: Sección C de la infografía ERC. G3a-A1 se divide por edad (≥65 vs <65 años).

    private func progressionRisk(vfg: VFGStage?, rac: RACStage?, age: Int) -> ProgressionRisk? {
        guard let vfg = vfg, let rac = rac else { return nil }
        switch (vfg, rac) {
        case (.g1, .a1), (.g2, .a1):           return .bajo
        case (.g1, .a2), (.g2, .a2):           return .moderado
        case (.g1, .a3), (.g2, .a3):           return .alto

        // G3a-A1 se divide por edad: ≥65 → bajo (verde), <65 → alto (naranja). FUENTE: infografía ERC.
        case (.g3a, .a1):                      return age >= 65 ? .bajo : .alto
        case (.g3a, .a2):                      return .alto
        case (.g3a, .a3):                      return .muyAlto

        case (.g3b, .a1):                      return .alto
        case (.g3b, .a2), (.g3b, .a3):         return .muyAlto

        case (.g4, .a1), (.g4, .a2):           return .muyAlto
        case (.g4, .a3):                       return .extremo

        case (.g5, _):                         return .extremo
        }
    }

    // MARK: - Metas, seguimiento y derivación (Secciones D y E)

    private let goals: [String] = [
        "Presión arterial < 130/80 mmHg.",
        "Albuminuria < 30 mg/g.",
        "Colesterol LDL < 70 mg/dL.",
        "HbA1c < 7% o según criterios de fragilidad."
    ]

    private func followUp(risk: ProgressionRisk?) -> String {
        guard let risk = risk else {
            return "Seguimiento según riesgo de progresión (ingrese VFGe y RAC para determinarlo)."
        }
        switch risk {
        case .bajo, .moderado:
            return "Control anual con exámenes en APS."
        case .alto:
            return "Control cada seis meses con exámenes en APS."
        case .muyAlto, .extremo:
            return "Manejo por especialista nivel 2° y control anual en APS (manejo conjunto)."
        }
    }

    private let referralSpecialist: [String] = [
        "Disminución de la VFGe > 50% en 3 meses.",
        "Síndrome nefrótico o síndrome nefrítico.",
        "Sospecha de injuria renal aguda.",
        "Razón proteinuria/creatinina (RPC) ≥200 mg/g.",
        "Personas con DM y RAC ≥30 mg/g, refractaria al tratamiento en dosis plena.",
        "Personas con HTA refractaria que utilizan ≥4 medicamentos en dosis plena.",
        "Hematuria glomerular en ≥2 ocasiones.",
        "Exámenes para derivar: creatinina plasmática, electrólitos, nitrógeno ureico, orina completa, RAC, hemograma + VHS, HbA1c (si tiene DM)."
    ]

    private let referralImmediate: [String] = [
        "VFGe <15 mL/min/1,73m² asociado a: edema pulmonar agudo, potasio ≥6 mEq/L, nitrógeno ureico ≥100 mg/dL, acidosis metabólica grave o síndrome urémico."
    ]

    private let vaccinations: [String] = [
        "Obligatorias en ERC 4-5 y en diálisis: anti-hepatitis B, anti-influenza, VNP-23 (>65 años).",
        "Vacunación especial según lineamiento vigente del Programa Nacional de Inmunizaciones."
    ]

    private let lifestyle: [String] = [
        "Eliminar el consumo de alcohol.",
        "Realizar al menos 30 minutos de actividad física diaria.",
        "Mantener un peso adecuado.",
        "Mantener una alimentación saludable.",
        "Evitar alimentos altos en sodio.",
        "Eliminar el consumo de tabaco."
    ]
}
