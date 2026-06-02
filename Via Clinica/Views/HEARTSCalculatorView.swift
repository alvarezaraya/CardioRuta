import SwiftUI

// MARK: - Calculadora HEARTS / OPS — Vista nativa
// FUENTE: PAHO/OPS HEARTS in the Americas (https://www.paho.org/cardioapp/web/)
// Tablas WHO/ISH 2019 para la región Sur de las Américas (Chile).

struct HEARTSCalculatorView: View {
    @Environment(\.dismiss) private var dismiss

    // Inputs
    @State private var sex: HEARTSSex = .male
    @State private var age: Double = 50
    @State private var smoker: Bool = false
    @State private var diabetes: Bool = false
    @State private var sbp: Double = 130
    @State private var hasLab: Bool = true
    @State private var cholesterol: Double = 200
    @State private var weight: Double = 75
    @State private var height: Double = 165

    private var bmi: Double {
        let hm = height / 100
        return weight / (hm * hm)
    }

    private var result: HEARTSResult {
        if hasLab {
            return HEARTSCalculator.shared.calculate(
                sex: sex, age: Int(age), smoker: smoker, diabetes: diabetes,
                sbp: Int(sbp), cholesterolMgdl: cholesterol
            )
        } else {
            return HEARTSCalculator.shared.calculate(
                sex: sex, age: Int(age), smoker: smoker, sbp: Int(sbp), bmi: bmi
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    inputsCard
                    resultCard
                    meetsCard
                    sourceFooterView
                }
                .padding()
            }
            .navigationTitle("Calculadora HEARTS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    // MARK: - Tarjeta de entradas

    private var inputsCard: some View {
        VStack(alignment: .leading, spacing: 16) {

            // Sexo
            VStack(alignment: .leading, spacing: 6) {
                Label("Sexo", systemImage: "person").font(.subheadline.weight(.medium))
                Picker("Sexo", selection: $sex) {
                    Text("Hombre").tag(HEARTSSex.male)
                    Text("Mujer").tag(HEARTSSex.female)
                }
                .pickerStyle(.segmented)
            }

            Divider()

            // Edad
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("Edad", systemImage: "calendar").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(age)) años").font(.subheadline.monospacedDigit())
                }
                Slider(value: $age, in: 40...79, step: 1)
                Text("Rango válido: 40–79 años").font(.caption2).foregroundStyle(.secondary)
            }

            Divider()

            // PA sistólica
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("Presión arterial sistólica", systemImage: "waveform.path.ecg")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(sbp)) mmHg").font(.subheadline.monospacedDigit())
                }
                Slider(value: $sbp, in: 90...200, step: 5)
                Text(sbpBandLabel(Int(sbp))).font(.caption2).foregroundStyle(.secondary)
            }

            Divider()

            // Factores de riesgo
            Group {
                Toggle(isOn: $smoker) {
                    Label("Fumador/a actual", systemImage: "smoke")
                        .font(.subheadline.weight(.medium))
                }
                Toggle(isOn: $diabetes) {
                    Label("Diabetes mellitus", systemImage: "cross.case")
                        .font(.subheadline.weight(.medium))
                }
            }

            Divider()

            // Modo lab / no-lab
            Toggle(isOn: $hasLab) {
                Label("Tengo colesterol total", systemImage: "drop.fill")
                    .font(.subheadline.weight(.medium))
            }

            if hasLab {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Colesterol total").font(.subheadline)
                        Spacer()
                        Text("\(Int(cholesterol)) mg/dL").font(.subheadline.monospacedDigit())
                    }
                    Slider(value: $cholesterol, in: 100...400, step: 5)
                    Text(cholBandLabel(cholesterol)).font(.caption2).foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sin colesterol — se usará el IMC").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text("Peso").font(.subheadline)
                        Spacer()
                        Text("\(Int(weight)) kg").font(.subheadline.monospacedDigit())
                    }
                    Slider(value: $weight, in: 40...160, step: 1)
                    HStack {
                        Text("Talla").font(.subheadline)
                        Spacer()
                        Text("\(Int(height)) cm").font(.subheadline.monospacedDigit())
                    }
                    Slider(value: $height, in: 140...210, step: 1)
                    Text("IMC: \(String(format: "%.1f", bmi)) kg/m² — \(bmiBandLabel(bmi))")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Tarjeta de resultado

    private var resultCard: some View {
        let r = result
        let color = riskColor(r.category)

        return VStack(spacing: 14) {
            // Indicador circular
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 110, height: 110)
                VStack(spacing: 2) {
                    Text("\(r.riskPercent)%")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                    Text("a 10 años").font(.caption).foregroundStyle(.secondary)
                }
            }

            // Etiqueta textual (accesibilidad — no depender solo del color)
            Text("Riesgo \(r.category.rawValue)")
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(r.category.thresholdLabel)
                .font(.caption)
                .foregroundStyle(.secondary)

            // Banda de riesgo visual
            riskBar(current: r.riskPercent)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Tarjeta de metas (OT PSCV 2017)

    private var meetsCard: some View {
        let r = result
        return VStack(alignment: .leading, spacing: 10) {
            Label("Metas según riesgo", systemImage: "checkmark.seal")
                .font(.headline)

            HEARTSGoalRow(icon: "drop.fill",       color: .indigo, text: r.category.ldlTarget)
            HEARTSGoalRow(icon: "waveform.path.ecg", color: .pink,  text: r.category.bpTarget)
            HEARTSGoalRow(icon: "calendar.badge.clock", color: .teal, text: r.category.followUp)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var sourceFooterView: some View {
        Text("Tablas WHO/ISH 2019 · Región Sur de las Américas (Chile) · PAHO/OPS HEARTS.\nMetas: OT PSCV MINSAL 2017.")
            .font(.system(size: 9))
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
    }

    // MARK: - Barra de riesgo

    private func riskBar(current: Int) -> some View {
        let bands: [(label: String, color: Color, range: ClosedRange<Int>)] = [
            ("Bajo",     .green,  0...4),
            ("Moderado", .yellow, 5...9),
            ("Alto",     .orange, 10...19),
            ("Muy alto", .red,    20...29),
            ("Crítico",  .purple, 30...100),
        ]
        return HStack(spacing: 3) {
            ForEach(bands, id: \.label) { band in
                let active = band.range.contains(current)
                RoundedRectangle(cornerRadius: 4)
                    .fill(active ? band.color : band.color.opacity(0.25))
                    .frame(height: active ? 18 : 12)
                    .overlay(
                        active ? Text(band.label).font(.system(size: 7).bold())
                            .foregroundStyle(.white) : nil
                    )
            }
        }
    }

    // MARK: - Labels descriptivos de bandas

    private func sbpBandLabel(_ sbp: Int) -> String {
        switch sbp {
        case ..<120: return "< 120 mmHg"
        case 120..<140: return "120–139 mmHg"
        case 140..<160: return "140–159 mmHg"
        case 160..<180: return "160–179 mmHg"
        default: return "≥ 180 mmHg"
        }
    }

    private func cholBandLabel(_ c: Double) -> String {
        switch c {
        case ..<155: return "< 155 mg/dL"
        case 155..<193: return "155–192 mg/dL"
        case 193..<232: return "193–231 mg/dL"
        case 232..<270: return "232–269 mg/dL"
        default: return "≥ 270 mg/dL"
        }
    }

    private func bmiBandLabel(_ bmi: Double) -> String {
        switch bmi {
        case ..<20: return "Bajo peso (< 20)"
        case 20..<25: return "Normal (20–24.9)"
        case 25..<30: return "Sobrepeso (25–29.9)"
        case 30..<35: return "Obesidad I (30–34.9)"
        default: return "Obesidad II+ (≥ 35)"
        }
    }

    private func riskColor(_ cat: HEARTSCategory) -> Color {
        switch cat {
        case .low:      return .green
        case .moderate: return .yellow
        case .high:     return .orange
        case .veryHigh: return .red
        case .critical: return .purple
        }
    }
}

private struct HEARTSGoalRow: View {
    let icon: String
    let color: Color
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background(color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7))
            Text(text).font(.footnote)
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    HEARTSCalculatorView()
}
