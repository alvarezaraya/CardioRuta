import SwiftUI

// MARK: - Calculadora HEARTS / OPS — Vista nativa
// FUENTE: PAHO/OPS HEARTS in the Americas (https://www.paho.org/cardioapp/web/)
// Tablas WHO/ISH 2019 para la región Sur de las Américas (Chile).
//
// Flujo fiel a la app oficial (Chile):
//   1. CRIBADO de condiciones previas (omiten la tabla):
//        · Historia de ECV establecida → Muy Alto Riesgo
//        · Enfermedad renal crónica    → Alto Riesgo
//        · Diabetes mellitus           → Alto Riesgo
//   2. Si ninguna está presente → estimación numérica por tabla.

struct HEARTSCalculatorView: View {
    @Environment(\.dismiss) private var dismiss

    // Cribado (fase 1)
    @State private var cvdHistory: Bool = false
    @State private var ckd: Bool = false
    @State private var diabetes: Bool = false

    // Tabla (fase 2)
    @State private var sex: HEARTSSex = .male
    @State private var age: Double = 50
    @State private var smoker: Bool = false
    @State private var sbp: Double = 130
    @State private var hasLab: Bool = true
    @State private var cholesterol: Double = 200
    @State private var weight: Double = 75
    @State private var height: Double = 165

    private var bmi: Double {
        let hm = height / 100
        return weight / (hm * hm)
    }

    /// ¿Alguna condición de cribado está activa?
    private var screeningActive: Bool { cvdHistory || ckd || diabetes }

    /// La tabla WHO/ISH solo está validada de 40 a 79 años.
    private var isOver80: Bool { Int(age) >= 80 }

    /// Resultado mostrado. `nil` cuando ≥80 años sin cribado (la tabla no aplica).
    private var result: HEARTSResult? {
        // Fase 1: cribado tiene prioridad y omite la tabla (aplica a cualquier edad).
        if let screened = HEARTSCalculator.shared.screen(
            cvdHistory: cvdHistory, chronicKidneyDisease: ckd, diabetes: diabetes
        ) {
            return screened
        }
        // ≥80 años sin cribado: la tabla no aplica.
        guard !isOver80 else { return nil }
        // Fase 2: estimación por tabla (diabetes ya descartada en el cribado).
        if hasLab {
            return HEARTSCalculator.shared.calculate(
                sex: sex, age: Int(age), smoker: smoker, diabetes: false,
                sbp: Int(sbp), cholesterolMgdl: cholesterol
            )
        } else {
            return HEARTSCalculator.shared.calculate(
                sex: sex, age: Int(age), smoker: smoker, sbp: Int(sbp), bmi: bmi
            )
        }
    }

    // MARK: - Metas (computadas según comorbilidad y edad)

    /// Meta de PA. FUENTE: Vía Clínica HTA (metas diferenciadas) + OT PSCV 2017 (≥80).
    private var bpGoal: String {
        if isOver80 {
            return "PA < 150/90 mmHg, manteniendo > 120/60 (≥80 años, OT PSCV)"
        }
        // Vía Clínica HTA: HTA con DM, ERC o ECV → < 130/80; solo HTA → < 140/90.
        if screeningActive {
            return "PA < 130/80 mmHg (HTA con DM, ERC o ECV)"
        }
        return "PA < 140/90 mmHg (HTA sin comorbilidad)"
    }

    /// Meta de HbA1c, solo si hay diabetes. Individualizada con valor sugerido.
    /// FUENTE: OT PSCV 2017, Tabla 2 (metas en ≥65 años).
    private var hba1cGoal: String? {
        guard diabetes else { return nil }
        return "HbA1c individualizada. Sugerido < 7%; en ≥65 años: 7–7,5% si autovalente, < 8% si frágil, < 8,5% si salud compleja"
    }

    /// Meta de LDL. nil cuando ≥80 sin categoría (sin estimación por tabla).
    private var ldlGoal: String {
        if let r = result { return r.category.ldlTarget }
        return "LDL: individualizar según evaluación clínica"
    }

    /// Frecuencia de seguimiento. nil cuando ≥80 sin categoría.
    private var followUpGoal: String {
        if let r = result { return r.category.followUp }
        return "Seguimiento según evaluación clínica"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    screeningCard
                    if !screeningActive {
                        inputsCard
                    }
                    if let r = result {
                        resultCard(r)
                    } else {
                        over80Card
                    }
                    meetsCard
                    sourceFooterView
                }
                .padding()
                .animation(.easeInOut(duration: 0.18), value: screeningActive)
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

    // MARK: - Tarjeta de cribado (fase 1)

    private var screeningCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Cribado de condiciones previas", systemImage: "checklist")
                .font(.headline)
            Text("Si alguna está presente, determina el riesgo directamente y se omite la estimación por tabla.")
                .font(.caption).foregroundStyle(.secondary)

            Toggle(isOn: $cvdHistory) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Historia de enfermedad cardiovascular").font(.subheadline.weight(.medium))
                    Text("Cardiopatía isquémica, ECV cerebrovascular o enfermedad vascular periférica → Muy Alto")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            Toggle(isOn: $ckd) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Enfermedad renal crónica").font(.subheadline.weight(.medium))
                    Text("→ Alto Riesgo").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Toggle(isOn: $diabetes) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Diabetes mellitus").font(.subheadline.weight(.medium))
                    Text("→ Alto Riesgo").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Tarjeta de entradas de la tabla (fase 2)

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
                    Text(isOver80 ? "≥ 80 años" : "\(Int(age)) años")
                        .font(.subheadline.monospacedDigit())
                }
                Slider(value: $age, in: 40...80, step: 1)
                Text(isOver80
                     ? "≥ 80 años: la tabla WHO/ISH no aplica (ver más abajo)."
                     : "Tabla validada de 40 a 79 años.")
                    .font(.caption2)
                    .foregroundStyle(isOver80 ? .orange : .secondary)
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

            // Tabaquismo
            Toggle(isOn: $smoker) {
                Label("Fumador/a actual", systemImage: "smoke")
                    .font(.subheadline.weight(.medium))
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

    private func resultCard(_ r: HEARTSResult) -> some View {
        let color = riskColor(r.category)

        return VStack(spacing: 14) {
            // Indicador circular
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 110, height: 110)
                VStack(spacing: 2) {
                    if let percent = r.riskPercent {
                        Text("\(percent)%")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(color)
                        Text("a 10 años").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "exclamationmark.shield.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(color)
                    }
                }
            }

            // Etiqueta textual (accesibilidad — no depender solo del color)
            Text("Riesgo \(r.category.rawValue)")
                .font(.title3.bold())
                .foregroundStyle(color)

            switch r.source {
            case .chart:
                Text(r.category.thresholdLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let percent = r.riskPercent {
                    riskBar(current: percent)
                }
            case .screening(let reason):
                Text(reason)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text("Determinado por cribado — no se usa la tabla WHO/ISH.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Tarjeta de metas
    // LDL y seguimiento: OT PSCV 2017 (por categoría RCV).
    // PA: Vía Clínica HTA (diferenciada por comorbilidad) + OT PSCV (≥80).
    // HbA1c: OT PSCV 2017, Tabla 2 (solo si hay diabetes).

    private var meetsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Metas según riesgo", systemImage: "checkmark.seal")
                .font(.headline)

            HEARTSGoalRow(icon: "drop.fill",        color: .indigo, text: ldlGoal)
            HEARTSGoalRow(icon: "waveform.path.ecg", color: .pink,  text: bpGoal)
            if let hba1c = hba1cGoal {
                HEARTSGoalRow(icon: "percent", color: .teal, text: hba1c)
            }
            HEARTSGoalRow(icon: "calendar.badge.clock", color: .blue, text: followUpGoal)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Tarjeta ≥80 años (la tabla no aplica)

    private var over80Card: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.orange.opacity(0.15)).frame(width: 110, height: 110)
                Image(systemName: "person.crop.circle.badge.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(.orange)
            }
            Text("Tabla no aplicable")
                .font(.title3.bold())
                .foregroundStyle(.orange)
            Text("La tabla WHO/ISH solo está validada de 40 a 79 años. En personas de ≥80 años use el criterio clínico y las metas individualizadas que se indican abajo.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var sourceFooterView: some View {
        VStack(spacing: 6) {
            Text("Tablas WHO/ISH 2019 · Región Sur de las Américas (Chile). Metas de PA/LDL según OT PSCV MINSAL 2017.")
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
            SourceFooter(source: .hearts)
            SourceFooter(source: .pscv)
        }
        .frame(maxWidth: .infinity)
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
