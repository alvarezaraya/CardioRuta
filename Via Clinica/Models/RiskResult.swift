import Foundation

// MARK: - Resultado del cálculo de riesgo CV

struct RiskResult {
    /// Porcentaje estimado de riesgo CV global a 10 años (OMS 2019).
    /// Nil si la tabla no cubre el rango del paciente.
    let riskPercent: Int?

    /// Categoría final (puede diferir de lo que daría el % si se aplicó override).
    let category: RiskCategory

    /// Indica si la categoría fue determinada por override clínico (no por tabla).
    let overrideApplied: Bool

    /// Descripción del override activo, para mostrar en UI.
    let overrideReason: String?

    /// Advertencias clínicas adicionales (ej. tabla no cubre la edad).
    let warnings: [String]

    // MARK: Constructores de conveniencia

    static func fromTable(percent: Int, warnings: [String] = []) -> RiskResult {
        RiskResult(
            riskPercent: percent,
            category: RiskCategory.from(riskPercent: percent),
            overrideApplied: false,
            overrideReason: nil,
            warnings: warnings
        )
    }

    static func fromOverride(reason: String, warnings: [String] = []) -> RiskResult {
        RiskResult(
            riskPercent: nil,
            category: .muyAlto,
            overrideApplied: true,
            overrideReason: reason,
            warnings: warnings
        )
    }
}
