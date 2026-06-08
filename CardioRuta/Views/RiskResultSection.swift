import SwiftUI

// MARK: - Sección de resultado de RCV (incrustable)
// Renderiza el semáforo de riesgo, advertencias, los módulos clínicos (ConductView) y el
// disclaimer. NO trae ScrollView ni barra de navegación propia: está pensada para incrustarse
// al final de una vista vertical (p. ej. la "Evaluación PSCV" de InputFlowView), de modo que
// el resultado se reporta automáticamente sin cambiar de pantalla — misma filosofía de la
// calculadora HEARTS.

struct RiskResultSection: View {
    let patient: Patient

    private var riskResult: RiskResult {
        RiskCalculator.shared.calculate(patient: patient)
    }

    var body: some View {
        VStack(spacing: 20) {
            // MARK: Semáforo principal
            semaphoreCard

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

    // MARK: - Semáforo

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
                VStack(alignment: .leading, spacing: 6) {
                    Label("Riesgo Alto automático — se omiten los demás indicadores",
                          systemImage: "bolt.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.red)
                    ForEach(riskResult.autoHighReasons, id: \.self) { reason in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption2).foregroundStyle(.red)
                            Text(reason).font(.footnote).multilineTextAlignment(.leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.red.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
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
