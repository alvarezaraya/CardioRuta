import SwiftUI

// MARK: - Categorías de riesgo cardiovascular (marco HEARTS-Chile / PSCV)
// FUENTE: Orientación Técnica PSCV MINSAL; enfoque de riesgo en 4 niveles.
// [CONFIRMAR cortes porcentuales exactos en OT PSCV actualizada]

enum RiskCategory: Int, Comparable, CaseIterable {
    case bajo = 0
    case moderado = 1
    case alto = 2
    case muyAlto = 3

    static func < (lhs: RiskCategory, rhs: RiskCategory) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .bajo:    return "Riesgo Bajo"
        case .moderado: return "Riesgo Moderado"
        case .alto:    return "Riesgo Alto"
        case .muyAlto: return "Riesgo Muy Alto"
        }
    }

    // Etiqueta corta para chips y badges
    var shortName: String {
        switch self {
        case .bajo:    return "Bajo"
        case .moderado: return "Moderado"
        case .alto:    return "Alto"
        case .muyAlto: return "Muy alto"
        }
    }

    // Color semáforo — accesibilidad: siempre acompañar con etiqueta textual
    var color: Color {
        switch self {
        case .bajo:    return .green
        case .moderado: return .yellow
        case .alto:    return Color(red: 1.0, green: 0.5, blue: 0.0) // naranja
        case .muyAlto: return .red
        }
    }

    var colorName: String {
        switch self {
        case .bajo:    return "Verde"
        case .moderado: return "Amarillo"
        case .alto:    return "Naranja"
        case .muyAlto: return "Rojo"
        }
    }

    /// Clasifica un porcentaje de riesgo a 10 años según umbrales PSCV.
    /// [CONFIRMAR CORTES EN FUENTE: OT PSCV / Vía Clínica MINSAL actualizada]
    static func from(riskPercent: Int) -> RiskCategory {
        switch riskPercent {
        case ..<10:  return .bajo
        case 10..<20: return .moderado
        case 20..<30: return .alto
        default:     return .muyAlto
        }
    }
}
