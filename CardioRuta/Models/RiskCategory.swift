import SwiftUI

// MARK: - Categorías de riesgo cardiovascular (marco chileno PSCV / HEARTS)
// FUENTE: Orientación Técnica PSCV 2017 (MINSAL); enfoque de riesgo en 3 niveles:
//         Bajo / Moderado / Alto. La Vía Clínica HTA define "RCV alto = puntaje ≥10%".

enum RiskCategory: Int, Comparable, CaseIterable, Identifiable {
    case bajo = 0
    case moderado = 1
    case alto = 2

    var id: Int { rawValue }

    static func < (lhs: RiskCategory, rhs: RiskCategory) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .bajo:     return "Riesgo Bajo"
        case .moderado: return "Riesgo Moderado"
        case .alto:     return "Riesgo Alto"
        }
    }

    // Etiqueta corta para chips y badges
    var shortName: String {
        switch self {
        case .bajo:     return "Bajo"
        case .moderado: return "Moderado"
        case .alto:     return "Alto"
        }
    }

    // Color semáforo — accesibilidad: siempre acompañar con etiqueta textual
    var color: Color {
        switch self {
        case .bajo:     return .green
        case .moderado: return .yellow
        case .alto:     return .red
        }
    }

    var colorName: String {
        switch self {
        case .bajo:     return "Verde"
        case .moderado: return "Amarillo"
        case .alto:     return "Rojo"
        }
    }

}
