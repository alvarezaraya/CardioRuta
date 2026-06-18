import Foundation

// MARK: - Calculadora de RCV según el Consenso de Expertos 2026
//
// FUENTE: "Consenso de Expertos — Enfoque de Riesgo para la Prevención de Enfermedades
//          Cardiovasculares y Cerebrovasculares 2026 (Resumen Ejecutivo)", MINSAL.
//
// Reproduce el algoritmo de 3 pasos del documento:
//
//   PASO 1 — Cribar condiciones que determinan automáticamente alto o MUY ALTO riesgo.
//   PASO 2 — Si se descartan, estimar el RCV a 10 años con el MODELO DE LA OMS, versión
//            "con pruebas de laboratorio" (tablas WHO/ISH — `HEARTSCalculator.southLab`,
//            ya incorporadas para HEARTS/OPS). Edad fuera de 40–74 se ancla a esos extremos.
//   PASO 3 — Clasificar (Bajo/Moderado/Alto/Muy alto) y subir una categoría si hay ECV
//            prematura familiar de 1° grado y/o síndrome metabólico.
//
// Es paralela a `RiskCalculator` (marco PSCV 2017 de 3 niveles): el motor 2026 se usa solo
// cuando el modo Consenso 2026 está activo. No reemplaza a las vías clínicas HTA/DM2/ERC.

final class Consensus2026Calculator {

    static let shared = Consensus2026Calculator()
    private init() {}

    func evaluate(patient: Patient) -> Consensus2026Result {
        // PASO 1 — Cribado de condiciones automáticas (muy alto / alto).
        let (autoCategory, reasons) = screen(patient: patient)
        if let autoCategory {
            return Consensus2026Result(
                category: autoCategory,
                riskPercent: nil,
                isAutoHigh: true,
                autoHighReasons: reasons,
                bumpedByModifier: false,
                baseCategory: nil,
                needsData: false,
                warnings: []
            )
        }

        // PASO 2 — Estimación por el modelo OMS con laboratorio. Requiere colesterol total.
        guard let chol = patient.totalCholesterol else {
            return Consensus2026Result(
                category: nil,
                riskPercent: nil,
                isAutoHigh: false,
                autoHighReasons: [],
                bumpedByModifier: false,
                baseCategory: nil,
                needsData: true,
                warnings: ["Ingrese el colesterol total: el Consenso 2026 usa el modelo de la OMS en su versión con pruebas de laboratorio."]
            )
        }

        // En personas <40 años se usa la banda 40–44; en >74 años, la banda 70–74 (Paso 2, nota 8).
        let anchoredAge = min(74, max(40, patient.age))
        // Sin condición automática, la diabetes ya habría disparado el Paso 1: aquí es false.
        let hearts = HEARTSCalculator.shared.calculate(
            sex: patient.sex == .male ? .male : .female,
            age: anchoredAge,
            smoker: patient.isSmoker,
            diabetes: false,
            sbp: patient.sbp,
            cholesterolMgdl: chol
        )
        let riskPercent = hearts.riskPercent ?? 0

        // PASO 3 — Clasificar y aplicar modificadores.
        let base = Consensus2026Calculator.categorize(riskPercent)
        let hasModifier = patient.prematureFamilyCVD || patient.metabolicSyndrome
        let final = hasModifier ? Consensus2026Category.bumpedUp(base) : base

        var warnings: [String] = []
        if hasModifier && final != base {
            warnings.append("Categoría ajustada de \(base.shortName) a \(final.shortName) por un modificador (ECV prematura familiar de 1° grado y/o síndrome metabólico).")
        }

        return Consensus2026Result(
            category: final,
            riskPercent: riskPercent,
            isAutoHigh: false,
            autoHighReasons: [],
            bumpedByModifier: hasModifier && final != base,
            baseCategory: base,
            needsData: false,
            warnings: warnings
        )
    }

    // MARK: - PASO 1: condiciones de alto / muy alto riesgo
    // FUENTE: Consenso 2026, Paso 1 (condiciones de MUY ALTO y de ALTO RCV).
    //
    // Devuelve la categoría automática (la más alta presente) y la lista de motivos. `nil` si no
    // hay ninguna condición → se debe estimar por tabla (Paso 2).

    private func screen(patient: Patient) -> (Consensus2026Category?, [String]) {
        var veryHigh: [String] = []
        var high: [String] = []

        // ECV documentada → MUY ALTO.
        if patient.hasEstablishedCVD || patient.hasAcuteMI {
            veryHigh.append("ECV documentada (IAM/angina inestable, enfermedad coronaria, ACV isquémico aterotrombótico, enfermedad aórtica o carotídea ateroesclerótica o enfermedad arterial periférica).")
        }

        // Hipercolesterolemia familiar o dislipidemia severa (Col-LDL ≥190 mg/dL):
        //   con ≥1 factor de riesgo mayor (DM, HTA y/o tabaquismo) → MUY ALTO; sin ellos → ALTO.
        if patient.hasSevereDyslipidemia {
            let majorFactors = patient.hasDiabetes || patient.hasHypertensionDx || patient.isSmoker
            if majorFactors {
                veryHigh.append("Hipercolesterolemia familiar o dislipidemia severa (Col-LDL ≥190 mg/dL) con uno o más factores de riesgo mayores (DM, HTA y/o tabaquismo).")
            } else {
                high.append("Hipercolesterolemia familiar o dislipidemia severa (Col-LDL ≥190 mg/dL) sin factores de riesgo mayores.")
            }
        }

        // Enfermedad renal crónica:
        //   etapa 4-5 (VFG <30) → MUY ALTO; etapa 3b (VFG <45) o RAC ≥30 persistente → ALTO.
        if let egfr = patient.eGFR, egfr < 30 {
            veryHigh.append("ERC etapa 4-5 (VFG <30 mL/min/1,73 m²).")
        } else if (patient.eGFR.map { $0 < 45 } ?? false)
                    || (patient.racMgG.map { $0 >= 30 } ?? false)
                    || patient.hasAdvancedCKD {
            high.append("ERC etapa 3b (VFG <45 mL/min/1,73 m²) o relación albúmina/creatinina ≥30 mg/g persistente.")
        }

        // Diabetes mellitus:
        //   con daño a órgano blanco → MUY ALTO; sin daño → ALTO.
        if patient.hasDiabetes {
            if patient.hasDMTargetOrganDamage {
                veryHigh.append("DM con daño a órgano blanco (retinopatía y/o neuropatía diabética, incluye riesgo de ulceración moderado, alto o máximo).")
            } else {
                high.append("DM sin daño a órgano blanco.")
            }
        }

        // HTA resistente → ALTO.
        if patient.isRefractoryHTN {
            high.append("HTA resistente (no logra metas de PA con ≥3 fármacos incluido un diurético, o las logra con ≥4 fármacos).")
        }

        if !veryHigh.isEmpty {
            return (.muyAlto, veryHigh + high)
        }
        if !high.isEmpty {
            return (.alto, high)
        }
        return (nil, [])
    }

    // MARK: - PASO 3: clasificación según % de riesgo a 10 años
    // FUENTE: Consenso 2026, Paso 3 — Bajo <5%, Moderado 5–<10%, Alto 10–<20%, Muy alto ≥20%.

    static func categorize(_ risk: Int) -> Consensus2026Category {
        switch risk {
        case ..<5:    return .bajo
        case 5..<10:  return .moderado
        case 10..<20: return .alto
        default:      return .muyAlto
        }
    }
}
