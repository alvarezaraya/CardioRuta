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
                    .fill(riskResult.category.color.opacity(0.2))
                    .frame(width: 120, height: 120)
                VStack(spacing: 4) {
                    if let pct = riskResult.riskPercent {
                        Text("\(pct)%")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                        Text("a 10 años")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(riskResult.category.color)
                    }
                }
            }

            // Etiqueta textual (accesibilidad — no depender solo del color)
            Text(riskResult.category.displayName)
                .font(.title2.bold())
                .foregroundStyle(riskResult.category.color)

            Text("Color: \(riskResult.category.colorName)")
                .font(.caption)
                .foregroundStyle(.secondary)

            if riskResult.overrideApplied, let reason = riskResult.overrideReason {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                    Text(reason)
                        .font(.footnote)
                        .multilineTextAlignment(.leading)
                }
                .padding(10)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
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
