import SwiftUI

// MARK: - Sección de resultado de RCV (incrustable)
// Renderiza el semáforo de riesgo, advertencias, los módulos clínicos (ConductView) y el
// disclaimer. NO trae ScrollView ni barra de navegación propia: está pensada para incrustarse
// al final de una vista vertical (p. ej. la "Evaluación PSCV" de InputFlowView), de modo que
// el resultado se reporta automáticamente sin cambiar de pantalla — misma filosofía de la
// calculadora HEARTS.
//
// El método de cálculo lo decide el toggle `consensus2026Enabled` (AboutView): el marco PSCV
// 2017 (Framingham-Chile, 3 niveles) o el Consenso de Expertos 2026 (modelo OMS, 4 categorías
// y metas del Paso 4). Las vías clínicas (ConductView) reciben en ambos casos un `RiskResult`.

struct RiskResultSection: View {
    let patient: Patient

    @AppStorage("consensus2026Enabled") private var consensus2026Enabled = false

    private var consensusResult: Consensus2026Result {
        Consensus2026Calculator.shared.evaluate(patient: patient)
    }

    /// `RiskResult` de 3 niveles que consumen los módulos de conducta. En modo Consenso 2026 se
    /// deriva del resultado 2026 (para que las conductas sean coherentes con el semáforo mostrado).
    private var riskResult: RiskResult {
        consensus2026Enabled
            ? consensusResult.asRiskResult
            : RiskCalculator.shared.calculate(patient: patient)
    }

    var body: some View {
        VStack(spacing: 20) {
            // MARK: Semáforo principal
            if consensus2026Enabled {
                consensusSemaphoreCard
                if consensusResult.category != nil {
                    consensusTargetsCard
                }
            } else {
                semaphoreCard
            }

            // MARK: Advertencias
            if !riskResult.warnings.isEmpty {
                warningsSection
            }

            // MARK: Módulos clínicos
            ConductView(patient: patient, riskResult: riskResult)

            // MARK: Disclaimer
            disclaimerFooter
        }
    }

    // MARK: - Semáforo (PSCV 2017, Framingham-Chile)

    private var semaphoreCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((riskResult.category?.color ?? .gray).opacity(0.2))
                    .frame(width: 120, height: 120)
                Image(systemName: riskResult.category == nil ? "questionmark" : "heart.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(riskResult.category?.color ?? .gray)
            }

            // Etiqueta textual (accesibilidad — no depender solo del color)
            if let category = riskResult.category {
                Text(category.displayName)
                    .font(.title2.bold())
                    .foregroundStyle(category.color)
                if let percent = riskResult.riskPercent {
                    Text("Riesgo coronario estimado: \(percent)% a 10 años (Framingham, Anexo 9)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Text("Color: \(category.colorName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("RCV no estratificado")
                    .font(.title3.bold())
                    .foregroundStyle(.secondary)
            }

            // Pesquisa prioritaria: motivos del riesgo alto automático
            if riskResult.isAutoHigh {
                autoHighReasonsBlock(
                    title: "Riesgo Alto automático — se omiten los demás indicadores",
                    reasons: riskResult.autoHighReasons,
                    tint: .red
                )
            }

            if riskResult.needsExternalStratification {
                Text("No se pudo estimar el RCV por las tablas de Framingham: complete el colesterol total o, si la edad está fuera de 35–74 años, use el criterio clínico. Revise las advertencias.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            SourceFooter(source: .pscv)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Semáforo (Consenso de Expertos 2026)

    private var consensusSemaphoreCard: some View {
        let result = consensusResult
        return VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((result.category?.color ?? .gray).opacity(0.2))
                    .frame(width: 120, height: 120)
                Image(systemName: result.category == nil ? "questionmark" : "heart.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(result.category?.color ?? .gray)
            }

            Label("Consenso de Expertos 2026", systemImage: "slider.horizontal.3")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            if let category = result.category {
                Text(category.displayName)
                    .font(.title2.bold())
                    .foregroundStyle(category.color)
                Text("Categoría: \(category.thresholdLabel)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let percent = result.riskPercent {
                    Text("Riesgo CV estimado: \(percent)% a 10 años (modelo OMS con laboratorio)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Text("Color: \(category.colorName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("RCV no estratificado")
                    .font(.title3.bold())
                    .foregroundStyle(.secondary)
            }

            // Pesquisa del Paso 1: motivos del riesgo automático (alto / muy alto).
            if result.isAutoHigh, let category = result.category {
                autoHighReasonsBlock(
                    title: "\(category.displayName) automático (Paso 1) — se omite la estimación por tabla",
                    reasons: result.autoHighReasons,
                    tint: category.color
                )
            }

            if result.needsData {
                Text("Ingrese el colesterol total para estimar el RCV por el modelo OMS (versión con laboratorio).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            SourceFooter(source: .consenso2026)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Metas terapéuticas (Paso 4 del Consenso 2026)

    @ViewBuilder
    private var consensusTargetsCard: some View {
        if let category = consensusResult.category {
            VStack(alignment: .leading, spacing: 10) {
                Label("Metas terapéuticas (Consenso 2026 · Paso 4)", systemImage: "target")
                    .font(.subheadline.weight(.semibold))

                targetRow(label: "Colesterol LDL", value: category.ldlTarget)
                targetRow(label: "Presión arterial", value: category.bpTarget)
                if let hba1c = category.hba1cTarget {
                    targetRow(label: "Hemoglobina glicosilada", value: hba1c)
                }

                Divider()
                targetRow(label: "Frecuencia de control", value: category.followUp)

                Text("Promover un estilo de vida saludable en toda categoría. Individualizar la meta de PA en ≥80 años, fragilidad, disautonomía o expectativa de vida <3 años; individualizar la HbA1c en personas mayores con DM2 y criterios de fragilidad.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                SourceFooter(source: .consenso2026)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func targetRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(width: 160, alignment: .leading)
            Text(value)
                .font(.footnote.weight(.medium))
            Spacer(minLength: 0)
        }
    }

    // MARK: - Bloque de motivos del riesgo automático (compartido por ambos semáforos)

    private func autoHighReasonsBlock(title: String, reasons: [String], tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: "bolt.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
            ForEach(reasons, id: \.self) { reason in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption2).foregroundStyle(tint)
                    Text(reason).font(.footnote).multilineTextAlignment(.leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(tint.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Advertencias

    private var warningsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Advertencias", systemImage: "exclamationmark.triangle")
                .font(.headline)
            ForEach(riskResult.warnings, id: \.self) { warning in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                        .padding(.top, 6)
                    Text(warning).font(.footnote)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.yellow.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Disclaimer

    private var disclaimerFooter: some View {
        Text("Herramienta de apoyo a la decisión clínica. No reemplaza el juicio del profesional de salud ni la consulta médica presencial. No es guía de automedicación.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal)
    }
}

#Preview {
    ScrollView { RiskResultSection(patient: Patient()).padding() }
}
