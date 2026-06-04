import Foundation

// MARK: - Resultado de la estratificación de RCV

struct RiskResult {
    /// Categoría de RCV. `nil` cuando no se pudo estimar (falta colesterol o edad fuera de 35-74).
    let category: RiskCategory?

    /// Riesgo coronario a 10 años (%) cuando se estimó por las tablas de Framingham.
    /// `nil` si el riesgo es alto automático o no se pudo estimar.
    let riskPercent: Int?

    /// true si una condición de pesquisa prioritaria fija el riesgo en Alto.
    let isAutoHigh: Bool

    /// Motivos por los que el riesgo es Alto automático (se muestran en la UI).
    let autoHighReasons: [String]

    /// true si no hay condición automática y no se pudo estimar el RCV (faltan datos / fuera de rango).
    let needsExternalStratification: Bool

    let warnings: [String]

    /// Conveniencia: el paciente está en Riesgo Alto.
    var isHigh: Bool { category == .alto }

    // MARK: Constructores

    static func autoHigh(reasons: [String]) -> RiskResult {
        RiskResult(
            category: .alto,
            riskPercent: nil,
            isAutoHigh: true,
            autoHighReasons: reasons,
            needsExternalStratification: false,
            warnings: []
        )
    }

    /// Estimación por las tablas de Framingham-Chile (OT PSCV 2017, Anexo 9).
    static func estimated(category: RiskCategory, riskPercent: Int, warnings: [String] = []) -> RiskResult {
        RiskResult(
            category: category,
            riskPercent: riskPercent,
            isAutoHigh: false,
            autoHighReasons: [],
            needsExternalStratification: false,
            warnings: warnings
        )
    }

    static func undetermined(warnings: [String] = []) -> RiskResult {
        RiskResult(
            category: nil,
            riskPercent: nil,
            isAutoHigh: false,
            autoHighReasons: [],
            needsExternalStratification: true,
            warnings: warnings
        )
    }
}
