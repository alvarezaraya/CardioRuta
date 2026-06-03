import Foundation

// MARK: - Resultado de la estratificación de RCV

struct RiskResult {
    /// Categoría de RCV. `nil` cuando no se determinó automáticamente
    /// (requiere estratificación con calculadora HEARTS / OT PSCV).
    let category: RiskCategory?

    /// true si una condición de pesquisa prioritaria fija el riesgo en Alto.
    let isAutoHigh: Bool

    /// Motivos por los que el riesgo es Alto automático (se muestran en la UI).
    let autoHighReasons: [String]

    /// true si no hay condición automática y falta estratificar el RCV.
    let needsExternalStratification: Bool

    let warnings: [String]

    /// Conveniencia: el paciente está en Riesgo Alto.
    var isHigh: Bool { category == .alto }

    // MARK: Constructores

    static func autoHigh(reasons: [String]) -> RiskResult {
        RiskResult(
            category: .alto,
            isAutoHigh: true,
            autoHighReasons: reasons,
            needsExternalStratification: false,
            warnings: []
        )
    }

    static func manual(_ category: RiskCategory) -> RiskResult {
        RiskResult(
            category: category,
            isAutoHigh: false,
            autoHighReasons: [],
            needsExternalStratification: false,
            warnings: []
        )
    }

    static func undetermined(warnings: [String] = []) -> RiskResult {
        RiskResult(
            category: nil,
            isAutoHigh: false,
            autoHighReasons: [],
            needsExternalStratification: true,
            warnings: warnings
        )
    }
}
