import SwiftUI

// MARK: - Categorías de RCV del Consenso de Expertos 2026
//
// FUENTE: "Consenso de Expertos — Enfoque de Riesgo para la Prevención de Enfermedades
//          Cardiovasculares y Cerebrovasculares 2026 (Resumen Ejecutivo)", MINSAL,
//          Depto. de Enfermedades No Transmisibles.
//
// A diferencia del marco PSCV 2017 (3 niveles, sin "muy alto"), el Consenso 2026 reintroduce
// la categoría MUY ALTO y reordena los cortes del riesgo a 10 años (Paso 3):
//   Bajo <5% · Moderado 5–<10% · Alto 10–<20% · Muy alto ≥20% (fusiona "crítico").
// Esta categoría es independiente del enum `RiskCategory` (que sigue gobernando el flujo PSCV
// clásico de 3 niveles); solo se usa cuando el modo Consenso 2026 está activo.

enum Consensus2026Category: Int, Comparable, CaseIterable, Identifiable {
    case bajo = 0
    case moderado = 1
    case alto = 2
    case muyAlto = 3

    var id: Int { rawValue }

    static func < (lhs: Consensus2026Category, rhs: Consensus2026Category) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .bajo:     return "Riesgo Bajo"
        case .moderado: return "Riesgo Moderado"
        case .alto:     return "Riesgo Alto"
        case .muyAlto:  return "Riesgo Muy Alto"
        }
    }

    var shortName: String {
        switch self {
        case .bajo:     return "Bajo"
        case .moderado: return "Moderado"
        case .alto:     return "Alto"
        case .muyAlto:  return "Muy alto"
        }
    }

    // Corte del riesgo a 10 años (Paso 3). "Muy alto" incluye el antiguo "crítico" (≥20%).
    var thresholdLabel: String {
        switch self {
        case .bajo:     return "< 5%"
        case .moderado: return "5 – < 10%"
        case .alto:     return "10 – < 20%"
        case .muyAlto:  return "≥ 20%"
        }
    }

    // Color semáforo — accesibilidad: siempre acompañar con etiqueta textual.
    var color: Color {
        switch self {
        case .bajo:     return .green
        case .moderado: return .yellow
        case .alto:     return .orange
        case .muyAlto:  return .red
        }
    }

    var colorName: String {
        switch self {
        case .bajo:     return "Verde"
        case .moderado: return "Amarillo"
        case .alto:     return "Naranjo"
        case .muyAlto:  return "Rojo"
        }
    }

    // MARK: Metas terapéuticas (Paso 4)
    // FUENTE: Consenso 2026, Paso 4 — "Identificar las metas terapéuticas según categoría de RCV".

    /// Meta de Colesterol LDL.
    var ldlTarget: String {
        switch self {
        case .bajo:     return "< 130 mg/dL"
        case .moderado: return "< 100 mg/dL"
        case .alto:     return "< 70 mg/dL"
        case .muyAlto:  return "< 55 mg/dL"
        }
    }

    /// Meta de presión arterial.
    var bpTarget: String {
        switch self {
        case .bajo, .moderado: return "< 140/90 mmHg"
        case .alto, .muyAlto:  return "< 130/80 mmHg"
        }
    }

    /// Meta de HbA1c (solo definida en categorías alto/muy alto; `nil` en bajo/moderado).
    var hba1cTarget: String? {
        switch self {
        case .bajo, .moderado: return nil
        case .alto, .muyAlto:  return "< 7%"
        }
    }

    // MARK: Frecuencia de controles (Paso 6)
    // FUENTE: Consenso 2026, Paso 6 — frecuencia de controles en quienes logran metas.

    var followUp: String {
        switch self {
        case .bajo:     return "Control cada 6 a 12 meses"
        case .moderado: return "Control cada 4 a 6 meses"
        case .alto, .muyAlto: return "Control cada 3 meses"
        }
    }

    /// Sube una categoría (el muy alto se mantiene). FUENTE: Consenso 2026, Paso 3 (modificadores).
    static func bumpedUp(_ c: Consensus2026Category) -> Consensus2026Category {
        Consensus2026Category(rawValue: min(c.rawValue + 1, Consensus2026Category.muyAlto.rawValue)) ?? .muyAlto
    }
}

// MARK: - Resultado de la estratificación según el Consenso 2026

struct Consensus2026Result {
    /// Categoría final de RCV. `nil` cuando faltan datos para estimar (sin colesterol).
    let category: Consensus2026Category?
    /// Riesgo a 10 años (%) cuando se estimó por el modelo OMS. `nil` si proviene del cribado
    /// (Paso 1) o no se pudo estimar.
    let riskPercent: Int?
    /// true si una condición del Paso 1 determina automáticamente alto/muy alto riesgo.
    let isAutoHigh: Bool
    /// Motivos del riesgo automático (Paso 1), prefijados por su nivel.
    let autoHighReasons: [String]
    /// true si un modificador (ECV prematura familiar / síndrome metabólico) subió la categoría.
    let bumpedByModifier: Bool
    /// Categoría estimada por la tabla antes de aplicar modificadores (para mostrar el ajuste).
    let baseCategory: Consensus2026Category?
    /// true si no hay condición automática y faltan datos para estimar (sin colesterol).
    let needsData: Bool
    let warnings: [String]

    /// Mapea el resultado del Consenso 2026 al `RiskResult` de 3 niveles que consumen los
    /// módulos de conducta (HTA/DM2/ERC). "Muy alto" y "alto" se colapsan en `.alto` (que es
    /// lo que esos módulos interpretan como `isHigh`).
    var asRiskResult: RiskResult {
        if isAutoHigh {
            return .autoHigh(reasons: autoHighReasons)
        }
        guard let category, let riskPercent else {
            return .undetermined(warnings: warnings)
        }
        let mapped: RiskCategory
        switch category {
        case .bajo:             mapped = .bajo
        case .moderado:         mapped = .moderado
        case .alto, .muyAlto:   mapped = .alto
        }
        return .estimated(category: mapped, riskPercent: riskPercent, warnings: warnings)
    }
}
