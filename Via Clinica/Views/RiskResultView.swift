import SwiftUI

struct RiskResultView: View {
    let patient: Patient
    @Environment(\.dismiss) private var dismiss

    private var riskResult: RiskResult {
        RiskCalculator.shared.calculate(patient: patient)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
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
            .padding()
        }
        .navigationTitle("Resultado")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Nueva evaluación") { dismiss() }
            }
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
                Text("Sin condiciones de riesgo alto automático. Estratifique el RCV con la calculadora HEARTS (disponible en la pantalla de inicio) o la OT PSCV 2017.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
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
    NavigationStack {
        RiskResultView(patient: Patient())
    }
}
