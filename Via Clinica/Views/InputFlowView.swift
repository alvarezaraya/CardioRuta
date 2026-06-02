import SwiftUI

// MARK: - Flujo de ingreso de datos (paso a paso)

struct InputFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var patient = Patient()
    @State private var step = 0
    @State private var showResult = false

    private let totalSteps = 4

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Barra de progreso
                ProgressView(value: Double(step + 1), total: Double(totalSteps))
                    .padding(.horizontal)
                    .padding(.top, 8)

                Text("Paso \(step + 1) de \(totalSteps)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                // Contenido por paso
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        switch step {
                        case 0: stepDemograficos
                        case 1: stepFactoresRiesgo
                        case 2: stepOverrides
                        case 3: stepOpcionales
                        default: EmptyView()
                        }
                    }
                    .padding()
                }

                Divider()

                // Navegación
                HStack(spacing: 16) {
                    if step > 0 {
                        Button("Atrás") { step -= 1 }
                            .buttonStyle(.bordered)
                    }
                    Spacer()
                    if step < totalSteps - 1 {
                        Button("Siguiente") { step += 1 }
                            .buttonStyle(.borderedProminent)
                    } else {
                        Button("Ver resultado") { showResult = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .navigationTitle("Evaluación PSCV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .navigationDestination(isPresented: $showResult) {
                RiskResultView(patient: patient)
            }
        }
    }

    // MARK: - Paso 1: Datos demográficos

    @ViewBuilder
    private var stepDemograficos: some View {
        SectionHeader(title: "Datos del paciente", subtitle: "Variables para el cálculo de riesgo CV")

        LabeledRow(label: "Sexo") {
            Picker("Sexo", selection: $patient.sex) {
                ForEach(Sex.allCases) { s in
                    Text(s.rawValue).tag(s)
                }
            }
            .pickerStyle(.segmented)
        }

        LabeledRow(label: "Edad: \(patient.age) años") {
            Slider(value: Binding(
                get: { Double(patient.age) },
                set: { patient.age = Int($0) }
            ), in: 30...85, step: 1)
        }

        LabeledRow(label: "PAS (mmHg): \(patient.sbp)") {
            Slider(value: Binding(
                get: { Double(patient.sbp) },
                set: { patient.sbp = Int($0) }
            ), in: 90...220, step: 5)
        }

        LabeledRow(label: "PAD (mmHg): \(patient.dbp ?? 80)") {
            Slider(value: Binding(
                get: { Double(patient.dbp ?? 80) },
                set: { patient.dbp = Int($0) }
            ), in: 50...140, step: 5)
        }

        if patient.age < 40 || patient.age > 74 {
            InfoBanner(text: "Las tablas OMS 2019 cubren 40-74 años. Fuera de ese rango se aplicará juicio clínico.")
        }
        if patient.age >= 80 {
            InfoBanner(text: "≥80 años: la Vía Clínica HTA estandarizada no aplica (manejo individualizado).")
        }
    }

    // MARK: - Paso 2: Factores de riesgo CV

    @ViewBuilder
    private var stepFactoresRiesgo: some View {
        SectionHeader(title: "Factores de riesgo", subtitle: "Para motor de riesgo OMS 2019")

        Toggle("Fumador activo", isOn: $patient.smoker)
        Toggle("Diabetes mellitus tipo 2", isOn: $patient.hasDiabetes)

        Divider()

        Text("Colesterol total (opcional)")
            .font(.headline)

        Toggle("Ingresar colesterol total", isOn: Binding(
            get: { patient.totalCholesterolMgdL != nil },
            set: { patient.totalCholesterolMgdL = $0 ? 190 : nil }
        ))

        if let chol = patient.totalCholesterolMgdL {
            LabeledRow(label: "Colesterol total: \(chol) mg/dL") {
                Slider(value: Binding(
                    get: { Double(chol) },
                    set: { patient.totalCholesterolMgdL = Int($0) }
                ), in: 100...400, step: 5)
            }
        } else {
            Text("Si no hay laboratorio disponible, se usará la tabla OMS sin colesterol.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Paso 3: Condiciones de riesgo alto (overrides)

    @ViewBuilder
    private var stepOverrides: some View {
        SectionHeader(
            title: "Condiciones de riesgo alto",
            subtitle: "Estas condiciones determinan riesgo alto independientemente de la tabla"
        )

        InfoBanner(text: "Si alguna aplica, el resultado será Riesgo Alto sin consultar la tabla OMS.")

        Toggle("ECV establecida", isOn: $patient.hasEstablishedCVD)
        Text("IAM previo, AVC isquémico, angina, revascularización, EAP")
            .font(.caption).foregroundStyle(.secondary).padding(.leading)

        Toggle("DM2 con daño de órgano blanco", isOn: $patient.hasDM2WithOrganDamage)
        Text("Nefropatía diabética, retinopatía, neuropatía autonómica o EVP")
            .font(.caption).foregroundStyle(.secondary).padding(.leading)

        Toggle("ERC avanzada (eGFR <45 o A3)", isOn: $patient.hasAdvancedCKD)
        Text("ERC estadio ≥3b o albuminuria ≥300 mg/g — Vía Clínica ERC MINSAL")
            .font(.caption).foregroundStyle(.secondary).padding(.leading)
    }

    // MARK: - Paso 4: Datos opcionales para módulos HTA y DM2

    @ViewBuilder
    private var stepOpcionales: some View {
        SectionHeader(title: "Datos para módulo HTA", subtitle: "Determinan grupo, meta de PA y criterios de exclusión — Vía Clínica HTA MINSAL")

        Group {
            Toggle("Enfermedad renal crónica (ERC)", isOn: $patient.hasEstablishedCKD)
            Text("Grupo HTA+ERC: meta <130/80 + estatina moderada")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)
            Toggle("Albuminuria ≥30 mg/g", isOn: $patient.hasAlbuminuria)
            Text("Reduce el umbral de inicio a PAS ≥130 mmHg")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)
        }

        Divider()

        Toggle("Ingresar eGFR", isOn: Binding(
            get: { patient.eGFR != nil },
            set: { patient.eGFR = $0 ? 60 : nil }
        ))

        if let egfr = patient.eGFR {
            LabeledRow(label: "eGFR: \(Int(egfr)) mL/min/1.73m²") {
                Slider(value: Binding(
                    get: { egfr },
                    set: { patient.eGFR = $0 }
                ), in: 5...120, step: 1)
            }
            if egfr < 30 {
                Text("eGFR <30 (ERC etapa 4-5): la Vía Clínica HTA no aplica.")
                    .font(.caption).foregroundStyle(.red).padding(.leading)
            }
        }

        Toggle("Ingresar RAC (albúmina/creatinina)", isOn: Binding(
            get: { patient.racMgG != nil },
            set: { patient.racMgG = $0 ? 20 : nil }
        ))
        if let rac = patient.racMgG {
            LabeledRow(label: "RAC: \(rac) mg/g") {
                Slider(value: Binding(
                    get: { Double(rac) },
                    set: { patient.racMgG = Int($0) }
                ), in: 0...1000, step: 5)
            }
            Text("VFGe y RAC permiten estadificar la ERC (mapa de progresión KDIGO).")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)
        }

        Divider()
        Text("Criterios de exclusión de la Vía Clínica HTA")
            .font(.headline)
        Group {
            Toggle("Mujer en edad fértil o embarazada", isOn: $patient.isPregnantOrChildbearing)
            Toggle("IAM (indicación perentoria)", isOn: $patient.hasRecentMI)
            Toggle("Insuficiencia cardíaca (indicación perentoria)", isOn: $patient.hasHeartFailure)
            Toggle("Insuficiencia hepática grave", isOn: $patient.hasSevereHepaticImpairment)
            Toggle("Alergia a losartán / amlodipino / HCT", isOn: $patient.allergyToProtocolDrugs)
        }

        if patient.hasDiabetes {
            Divider()
            Text("Datos para módulo DM2")
                .font(.headline)
            Toggle("Sintomática con baja de peso no intencionada", isOn: $patient.hasWeightLossOrSymptoms)
            Text("Baja de peso y/o HbA1c >10% → columna C (Insulina basal + MET)")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)
            Toggle("Criterios de fragilidad", isOn: $patient.isFragile)
            Toggle("Riesgo de hipoglucemia", isOn: $patient.hasHypoglycemiaRisk)

            Toggle("Ingresar HbA1c", isOn: Binding(
                get: { patient.hba1c != nil },
                set: { patient.hba1c = $0 ? 7.5 : nil }
            ))
            if let hba1c = patient.hba1c {
                LabeledRow(label: "HbA1c: \(String(format: "%.1f", hba1c))%") {
                    Slider(value: Binding(
                        get: { hba1c },
                        set: { patient.hba1c = $0 }
                    ), in: 5.0...15.0, step: 0.1)
                }
            }
        }
    }
}

// MARK: - Componentes auxiliares de UI

private struct SectionHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.title2.bold())
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

private struct LabeledRow<Content: View>: View {
    let label: String
    let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.subheadline.weight(.medium))
            content()
        }
    }
}

private struct InfoBanner: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill").foregroundStyle(.blue)
            Text(text).font(.caption)
        }
        .padding(10)
        .background(Color(.systemBlue).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    InputFlowView()
}
