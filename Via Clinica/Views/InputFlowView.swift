import SwiftUI

// MARK: - Flujo de ingreso de datos (paso a paso)
// El PRIMER paso es la pesquisa prioritaria de condiciones de riesgo alto automático:
// si alguna está presente, se puede ver el resultado de inmediato (se omiten los demás
// indicadores) sin dejar de poder ingresar datos para las recomendaciones de tratamiento.

struct InputFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var patient = Patient()
    @State private var step = 0
    @State private var showResult = false

    private let totalSteps = 4

    /// ¿Hay alguna condición de riesgo alto automático marcada?
    private var autoHighActive: Bool {
        patient.hasDiabetes
            || patient.hasEstablishedCVD
            || patient.hasAcuteMI
            || patient.hasHeartFailure
            || patient.hasDM2WithOrganDamage
            || patient.hasAdvancedCKD
            || (patient.eGFR.map { $0 < 45 } ?? false)
            || (patient.racMgG.map { $0 > 300 } ?? false)
            || patient.isRefractoryHTN
            || (patient.ldlMgDL.map { $0 > 190 } ?? false)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(step + 1), total: Double(totalSteps))
                    .padding(.horizontal).padding(.top, 8)

                Text("Paso \(step + 1) de \(totalSteps)")
                    .font(.caption).foregroundStyle(.secondary).padding(.top, 4)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        switch step {
                        case 0: stepPesquisa
                        case 1: stepDemografia
                        case 2: stepRenal
                        case 3: stepTratamiento
                        default: EmptyView()
                        }
                    }
                    .padding()
                }

                Divider()

                HStack(spacing: 16) {
                    if step > 0 {
                        Button("Atrás") { step -= 1 }.buttonStyle(.bordered)
                    }
                    Spacer()
                    if autoHighActive {
                        // RCV alto: acceso directo al resultado (se omiten los demás indicadores).
                        Button("Ver resultado") { showResult = true }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                    } else if step < totalSteps - 1 {
                        Button("Siguiente") { step += 1 }.buttonStyle(.borderedProminent)
                    } else {
                        Button("Ver resultado") { showResult = true }.buttonStyle(.borderedProminent)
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

    // MARK: - Paso 1: Pesquisa prioritaria de riesgo alto automático

    @ViewBuilder
    private var stepPesquisa: some View {
        SectionHeader(
            title: "Pesquisa de riesgo alto",
            subtitle: "Si alguna condición está presente, el resultado es Riesgo Alto de inmediato."
        )

        // ── Indicaciones perentorias ──────────────────────────────────────────
        // Situaciones que requieren manejo especializado urgente y excluyen al
        // paciente de la Vía Clínica HTA estandarizada.
        Text("Indicaciones perentorias")
            .font(.headline)
        Text("El protocolo escalonado HTA (Losartán/Amlodipino/HCT) no aplica. La farmacología la dicta la condición cardíaca activa. El paciente sigue en el PSCV como Riesgo Alto.")
            .font(.caption).foregroundStyle(.secondary)

        Group {
            Toggle("Infarto agudo al miocardio (IAM)", isOn: $patient.hasAcuteMI)
            Toggle("Insuficiencia cardíaca (IC)", isOn: $patient.hasHeartFailure)
        }

        Divider()

        // ── Condiciones de riesgo cardiovascular alto ─────────────────────────
        // Criterios independientes de alto riesgo CV (OT PSCV 2017, Anexo 9).
        // El paciente se mantiene en el PSCV con metas más estrictas.
        Text("Condiciones de riesgo cardiovascular alto")
            .font(.headline)
        Text("Determinan Riesgo Alto por sí solas. El paciente continúa en el PSCV con metas más exigentes.")
            .font(.caption).foregroundStyle(.secondary)

        Group {
            Toggle("Diabetes Mellitus 2", isOn: $patient.hasDiabetes)
            Toggle("ECV establecida (AVC, angina, revascularización, EAP)", isOn: $patient.hasEstablishedCVD)
            Toggle("DM2 con daño de órgano blanco", isOn: $patient.hasDM2WithOrganDamage)
            Toggle("ERC avanzada (VFGe <45 o RAC >300 mg/g)", isOn: $patient.hasAdvancedCKD)
            Toggle("HTA refractaria (≥3 fármacos incl. diurético, sin lograr meta)", isOn: $patient.isRefractoryHTN)
        }

        // LDL >190 mg/dL — criterio independiente de alto riesgo (OT PSCV 2017, Anexo 9)
        Toggle("Ingresar LDL (colesterol LDL)", isOn: Binding(
            get: { patient.ldlMgDL != nil },
            set: { patient.ldlMgDL = $0 ? 150 : nil }
        ))
        if let ldl = patient.ldlMgDL {
            LabeledRow(label: "LDL: \(Int(ldl)) mg/dL") {
                Slider(value: Binding(get: { ldl }, set: { patient.ldlMgDL = $0 }),
                       in: 50...350, step: 5)
            }
            if ldl > 190 {
                InfoBanner(text: "LDL >190 mg/dL: dislipidemia severa → Riesgo Alto automático (OT PSCV 2017).")
            }
        }
    }

    // MARK: - Paso 2: Demografía y presión arterial

    @ViewBuilder
    private var stepDemografia: some View {
        SectionHeader(title: "Datos del paciente", subtitle: "Edad y presión arterial")

        LabeledRow(label: "Edad: \(patient.age) años") {
            Slider(value: Binding(get: { Double(patient.age) },
                                  set: { patient.age = Int($0) }), in: 18...100, step: 1)
        }

        LabeledRow(label: "PAS (mmHg): \(patient.sbp)") {
            Slider(value: Binding(get: { Double(patient.sbp) },
                                  set: { patient.sbp = Int($0) }), in: 90...220, step: 5)
        }

        LabeledRow(label: "PAD (mmHg): \(patient.dbp ?? 80)") {
            Slider(value: Binding(get: { Double(patient.dbp ?? 80) },
                                  set: { patient.dbp = Int($0) }), in: 50...140, step: 5)
        }

        if patient.age >= 80 {
            InfoBanner(text: "≥80 años: la Vía Clínica HTA estandarizada no aplica (manejo individualizado).")
        }

        // Estratificación manual del RCV (solo si NO hay riesgo alto automático)
        if !autoHighActive {
            Divider()
            Text("Estratificación de RCV")
                .font(.headline)
            Text("Sin condiciones de riesgo alto automático. Estratifique el RCV con la calculadora HEARTS (disponible en la pantalla de inicio) o la OT PSCV 2017 e ingrese el nivel.")
                .font(.caption).foregroundStyle(.secondary)
            Picker("RCV", selection: Binding(
                get: { patient.manualRiskCategory },
                set: { patient.manualRiskCategory = $0 }
            )) {
                Text("No estratificado").tag(RiskCategory?.none)
                ForEach(RiskCategory.allCases) { c in
                    Text(c.shortName).tag(RiskCategory?.some(c))
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - Paso 3: Datos renales (ERC)

    @ViewBuilder
    private var stepRenal: some View {
        SectionHeader(title: "Función renal", subtitle: "Para estadiaje de ERC y umbral de tratamiento — Vía Clínica ERC MINSAL")

        Toggle("ERC confirmada (VFGe<60 o RAC≥30, ≥3 meses)", isOn: $patient.hasEstablishedCKD)
        Toggle("Albuminuria ≥30 mg/g", isOn: $patient.hasAlbuminuria)
        Text("Reduce el umbral de inicio de tratamiento HTA a PAS ≥130 mmHg.")
            .font(.caption).foregroundStyle(.secondary).padding(.leading)

        Divider()

        Toggle("Ingresar VFGe (eGFR)", isOn: Binding(
            get: { patient.eGFR != nil },
            set: { patient.eGFR = $0 ? 60 : nil }
        ))
        if let egfr = patient.eGFR {
            LabeledRow(label: "VFGe: \(Int(egfr)) mL/min/1.73m²") {
                Slider(value: Binding(get: { egfr }, set: { patient.eGFR = $0 }), in: 5...120, step: 1)
            }
            if egfr < 45 {
                Text("VFGe <45: ERC avanzada → Riesgo Alto automático.")
                    .font(.caption).foregroundStyle(.red).padding(.leading)
            }
        }

        Toggle("Ingresar RAC (albúmina/creatinina)", isOn: Binding(
            get: { patient.racMgG != nil },
            set: { patient.racMgG = $0 ? 20 : nil }
        ))
        if let rac = patient.racMgG {
            LabeledRow(label: "RAC: \(rac) mg/g") {
                Slider(value: Binding(get: { Double(rac) },
                                      set: { patient.racMgG = Int($0) }), in: 0...1000, step: 5)
            }
            Text("VFGe y RAC permiten estadificar la ERC (mapa de progresión KDIGO).")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)
        }
    }

    // MARK: - Paso 4: Datos para tratamiento (HTA exclusiones y DM2)

    @ViewBuilder
    private var stepTratamiento: some View {
        SectionHeader(title: "Datos para tratamiento", subtitle: "Exclusiones de la Vía Clínica HTA y datos de DM2")

        Text("Criterios de exclusión de la Vía Clínica HTA")
            .font(.headline)
        Group {
            Toggle("Mujer en edad fértil o embarazada", isOn: $patient.isPregnantOrChildbearing)
            Toggle("Insuficiencia hepática grave", isOn: $patient.hasSevereHepaticImpairment)
            Toggle("Alergia a losartán / amlodipino / HCT", isOn: $patient.allergyToProtocolDrugs)
        }
        Text("IAM e IC ya se ingresan en la pesquisa de riesgo alto (paso 1).")
            .font(.caption).foregroundStyle(.secondary).padding(.leading)

        if patient.hasDiabetes {
            Divider()
            Text("Datos para módulo DM2").font(.headline)
            Toggle("Sintomática con baja de peso no intencionada", isOn: $patient.hasWeightLossOrSymptoms)
            Text("Baja de peso y/o HbA1c >10% → columna C (Insulina basal + MET).")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)

            Toggle("Ingresar HbA1c", isOn: Binding(
                get: { patient.hba1c != nil },
                set: { patient.hba1c = $0 ? 7.5 : nil }
            ))
            if let hba1c = patient.hba1c {
                LabeledRow(label: "HbA1c: \(String(format: "%.1f", hba1c))%") {
                    Slider(value: Binding(get: { hba1c },
                                          set: { patient.hba1c = $0 }), in: 5.0...15.0, step: 0.1)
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
