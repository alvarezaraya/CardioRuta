import SwiftUI

// MARK: - Evaluación PSCV — Vista única vertical
// Misma filosofía que la calculadora HEARTS: una sola vista en la que se ingresan TODAS las
// secciones (pesquisa, datos del paciente + estimación de RCV, función renal, datos de
// tratamiento) apiladas en un único scroll vertical, y el resultado de RCV se reporta
// AUTOMÁTICAMENTE al final, sin cambiar de pantalla ni avanzar por pasos.
//
// El RCV se ESTIMA con los datos ingresados aquí mediante las tablas de Framingham-Chile
// (OT PSCV 2017, Anexo 9): no hay calculadora aparte ni selección manual de categoría. La
// pesquisa prioritaria sigue siendo la primera sección: si una condición de riesgo alto está
// presente, el resultado lo refleja de inmediato (se omiten los demás indicadores) y la vista
// se contrae, sin dejar de poder ingresar datos para las recomendaciones de tratamiento.
//
// Entradas de valores precisos: se usan campos numéricos; los sliders se reservan para los
// pocos casos en que aportan (p. ej. HbA1c con decimales).

struct InputFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var patient = Patient()

    /// Método de cálculo de RCV (toggle en AboutView). Gobierna la pesquisa (3 niveles PSCV vs.
    /// muy alto/alto del Consenso 2026) y qué campos del Paso 1 se muestran.
    @AppStorage("consensus2026Enabled") private var consensus2026Enabled = false

    /// ¿Hay alguna condición de riesgo alto automático? Se deriva del motor activo (única fuente
    /// de verdad), en vez de reduplicar la lista de condiciones en la vista.
    private var autoHighActive: Bool {
        consensus2026Enabled
            ? Consensus2026Calculator.shared.evaluate(patient: patient).isAutoHigh
            : RiskCalculator.shared.calculate(patient: patient).isAutoHigh
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if consensus2026Enabled {
                        InfoBanner(text: "Modo Consenso de Expertos 2026 activo: RCV en 4 categorías (modelo OMS con laboratorio) y metas del Paso 4. Cámbialo en «Acerca de».")
                    }

                    // "Datos del paciente" (sexo y edad) encabeza siempre la vista.
                    sectionCard { datosPaciente }
                    sectionCard { stepPesquisa }

                    // Las secciones de datos se muestran SIEMPRE, incluso con riesgo alto
                    // automático: aunque el riesgo ya esté determinado, la función renal
                    // (Vía ERC) y los datos de DM2 (IC estadio C, HbA1c ≥10%) condicionan el
                    // tratamiento, por lo que deben permanecer visibles. Las entradas propias
                    // de la estimación por Framingham sí se ocultan bajo riesgo alto (ver
                    // `estimacionRCV`), porque ahí ya no aportan.
                    sectionCard { estimacionRCV }
                    sectionCard { stepRenal }
                    sectionCard { stepTratamiento }

                    // Resultado automático al final (sin cambiar de vista).
                    Label("Resultado", systemImage: "arrow.down.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                    RiskResultSection(patient: patient)
                }
                .padding()
                .animation(.easeInOut(duration: 0.18), value: autoHighActive)
            }
            .navigationTitle("Evaluación PSCV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    /// Toggle del cribado con título y subtítulo opcional (el subtítulo detalla el criterio).
    private func cribadoToggle(_ title: String, _ subtitle: String? = nil, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.medium))
                if let subtitle {
                    Text(subtitle).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    /// Envoltura de tarjeta (estilo HEARTS) para cada sección de entrada.
    private func sectionCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Sección 1: Pesquisa prioritaria de riesgo alto automático

    @ViewBuilder
    private var stepPesquisa: some View {
        SectionHeader(
            title: "Cribado de condiciones previas",
            subtitle: "Si alguna condición está presente, el resultado es Riesgo Alto de inmediato."
        )

        // Criterios que por sí solos determinan Riesgo Alto: indicaciones perentorias (IAM/IC,
        // que además excluyen el protocolo escalonado HTA) y condiciones de alto riesgo CV
        // (OT PSCV 2017, Anexo 9). Su comportamiento es idéntico; se unifican bajo un solo título.
        Group {
            cribadoToggle("Infarto agudo al miocardio (IAM)", isOn: $patient.hasAcuteMI)
            cribadoToggle("Diabetes Mellitus tipo II", isOn: $patient.hasDiabetes)
            cribadoToggle("ECV establecida", "AVC, angina, revascularización, EAP", isOn: $patient.hasEstablishedCVD)
            cribadoToggle("Enfermedad Renal Crónica confirmada", ercCriterionSubtitle, isOn: $patient.hasAdvancedCKD)
            cribadoToggle("HTA refractaria", "≥3 fármacos incl. diurético, sin lograr meta", isOn: $patient.isRefractoryHTN)
            // Col-LDL >190 mg/dL — criterio independiente de alto riesgo (OT PSCV 2017, Anexo 9).
            // Solo interesa si supera el umbral, no el valor exacto → toggle directo del indicador.
            cribadoToggle("Dislipidemia severa", "Col-LDL ≥190 mg/dL", isOn: $patient.hasSevereDyslipidemia)

            // Consenso 2026: la HTA es un "factor de riesgo mayor" que, junto con la dislipidemia
            // severa, eleva la categoría a muy alto (Paso 1, nota 3). Solo se muestra en ese modo.
            if consensus2026Enabled {
                cribadoToggle("Diagnóstico de Hipertensión Arterial", "Factor de riesgo mayor (Consenso 2026, Paso 1)", isOn: $patient.hasHypertensionDx)
            }
        }
    }

    /// Criterio de ERC etapa 3+ que aplica según la edad (mapa KDIGO, celda G3a por edad):
    /// VFG <45 en ≥65 años, VFG <60 en <65 años. Mismo umbral que usa el motor.
    private var ercCriterionSubtitle: String {
        "VFG <\(Int(patient.advancedCKDThresholdEGFR)) o RAC ≥30 mg/g por ≥ 3 meses"
    }

    /// Criterios de síndrome metabólico (OT PSCV 2017, Anexo 9). Los cortes de CC y HDL son
    /// sexo-específicos (del propio paciente) → se muestra solo el de la selección de sexo.
    private var metabolicSyndromeSubtitle: String {
        let cc = patient.sex == .male ? "≥90" : "≥80"
        let hdl = patient.sex == .male ? "<40" : "<50"
        return "≥3 de: CC \(cc) cm, PA ≥130/85, TG ≥150, HDL \(hdl) mg/dL, glicemia ayuna ≥100 mg/dL"
    }

    // MARK: - Sección "Datos del paciente" (encabeza la vista): sexo y edad

    @ViewBuilder
    private var datosPaciente: some View {
        SectionHeader(title: "Datos del paciente", subtitle: "Sexo y edad")

        Picker("Sexo", selection: $patient.sex) {
            Text("Hombre").tag(Sex.male)
            Text("Mujer").tag(Sex.female)
        }
        .pickerStyle(.segmented)

        LabeledRow(label: "Edad: \(patient.age) años") {
            Slider(value: Binding(get: { Double(patient.age) },
                                  set: { patient.age = Int($0) }), in: 18...100, step: 1)
        }

        if patient.age >= 80 {
            InfoBanner(text: "≥80 años: la Vía Clínica HTA estandarizada no aplica (manejo individualizado).")
        }
    }

    // MARK: - Sección 2: Presión arterial y estimación de RCV (Framingham)

    @ViewBuilder
    private var estimacionRCV: some View {
        SectionHeader(title: "Presión arterial y estimación de RCV", subtitle: "Datos para estimar el riesgo cardiovascular a 10 años")

        LabeledRow(label: "PAS (mmHg): \(patient.sbp)") {
            Slider(value: Binding(get: { Double(patient.sbp) },
                                  set: { patient.sbp = Int($0) }), in: 90...220, step: 5)
        }
        LabeledRow(label: "PAD (mmHg): \(patient.dbp ?? 80)") {
            Slider(value: Binding(get: { Double(patient.dbp ?? 80) },
                                  set: { patient.dbp = Int($0) }), in: 50...140, step: 5)
        }

        // Entradas propias de la estimación por Framingham — solo relevantes cuando NO hay
        // una condición de riesgo alto automático (en ese caso el RCV ya es Alto).
        if !autoHighActive {
            Divider()

            Toggle("Fumador/a actual", isOn: $patient.isSmoker).font(.subheadline)

            Toggle("Ingresar colesterol total", isOn: Binding(
                get: { patient.totalCholesterol != nil },
                set: { patient.totalCholesterol = $0 ? 200 : nil }
            )).font(.subheadline)
            if let chol = patient.totalCholesterol {
                LabeledRow(label: "Colesterol total: \(Int(chol)) mg/dL") {
                    Slider(value: Binding(get: { chol }, set: { patient.totalCholesterol = $0 }),
                           in: 120...340, step: 5)
                }
            }

            // El ajuste por HDL solo aplica a las tablas de Framingham-Chile (Anexo 9); el modelo
            // OMS con laboratorio del Consenso 2026 no usa HDL, por eso se oculta en ese modo.
            if !consensus2026Enabled {
                Toggle("Ajustar por HDL", isOn: Binding(
                    get: { patient.hdlCholesterol != nil },
                    set: { patient.hdlCholesterol = $0 ? 50 : nil }
                )).font(.subheadline)
                if let hdl = patient.hdlCholesterol {
                    LabeledRow(label: "Col-HDL: \(Int(hdl)) mg/dL") {
                        Slider(value: Binding(get: { hdl }, set: { patient.hdlCholesterol = $0 }),
                               in: 20...90, step: 1)
                    }
                }
            }

            Text("Modificadores de categoría").font(.subheadline.weight(.semibold))
            Group {
                cribadoToggle("ECV prematura en familiar 1° grado", "♂ <55 años · ♀ <65 años", isOn: $patient.prematureFamilyCVD)
                // FUENTE: OT PSCV 2017, Anexo 9 (nota al pie, pág. 51).
                cribadoToggle("Síndrome metabólico", metabolicSyndromeSubtitle, isOn: $patient.metabolicSyndrome)
            }
        }
    }

    // MARK: - Sección 3: Datos renales (ERC)

    @ViewBuilder
    private var stepRenal: some View {
        SectionHeader(title: "Función renal", subtitle: "Estadiaje de ERC y umbral de tratamiento — Vía Clínica ERC MINSAL")

        // Toggle maestro: gobierna si se ingresan valores renales. Apagado → se ocultan los
        // sliders y VFGe/RAC quedan en nil (el módulo ERC no se evalúa). Encendido → valores por
        // defecto para mostrar los sliders. Aparece siempre, también bajo riesgo alto, porque la
        // función renal condiciona el manejo según la Vía ERC.
        cribadoToggle(
            "Ingresar función renal (VFGe / RAC)",
            "Active para estadiar la ERC y ajustar el manejo renal.",
            isOn: Binding(
                get: { patient.eGFR != nil || patient.racMgG != nil },
                set: { on in
                    if on {
                        if patient.eGFR == nil { patient.eGFR = 90 }
                        if patient.racMgG == nil { patient.racMgG = 10 }
                    } else {
                        patient.eGFR = nil
                        patient.racMgG = nil
                    }
                }
            )
        )

        if patient.eGFR != nil || patient.racMgG != nil {
            LabeledRow(label: "VFGe (eGFR): \(Int(patient.eGFR ?? 90)) mL/min/1.73m²") {
                Slider(value: Binding(get: { patient.eGFR ?? 90 },
                                      set: { patient.eGFR = $0 }), in: 5...120, step: 1)
            }
            if let egfr = patient.eGFR, egfr < patient.advancedCKDThresholdEGFR {
                Text("VFGe <\(Int(patient.advancedCKDThresholdEGFR)) (según edad): ERC avanzada → Riesgo Alto automático.")
                    .font(.caption).foregroundStyle(.red).padding(.leading)
            }

            LabeledRow(label: "RAC: \(patient.racMgG ?? 10) mg/g") {
                Slider(value: Binding(get: { Double(patient.racMgG ?? 10) },
                                      set: { patient.racMgG = Int($0) }), in: 0...1000, step: 5)
            }
            if let rac = patient.racMgG, rac >= 30 {
                Text("RAC ≥30 mg/g: albuminuria → Riesgo Alto automático (OT Anexo 9). Además reduce el umbral de inicio HTA a PAS ≥130 mmHg.")
                    .font(.caption).foregroundStyle(.red).padding(.leading)
            }
        }
    }

    // MARK: - Sección 4: Datos para tratamiento (HTA exclusiones y DM2)

    @ViewBuilder
    private var stepTratamiento: some View {
        SectionHeader(title: "Criterios de Exclusión")

        Group {
            cribadoToggle("Insuficiencia cardíaca (IC)", "Indicación perentoria: el protocolo escalonado HTA no aplica", isOn: $patient.hasHeartFailure)
            cribadoToggle("Mujer en edad fértil o embarazada", "Losartán (ARA II) es teratogénico: el esquema estándar no aplica", isOn: $patient.isPregnantOrChildbearing)
            cribadoToggle("Insuficiencia hepática grave", "Contraindica el esquema: los fármacos son de metabolismo hepático", isOn: $patient.hasSevereHepaticImpairment)
            cribadoToggle("Alergia a losartán / amlodipino / HCT", "Impide usar uno o más fármacos del protocolo escalonado", isOn: $patient.allergyToProtocolDrugs)
        }
        .font(.subheadline)

        if patient.hasDiabetes {
            Divider()
            Text("Datos para módulo DM2").font(.subheadline.weight(.semibold))

            // Consenso 2026: la DM con daño a órgano blanco es de MUY ALTO riesgo; sin daño, ALTO
            // (Paso 1, nota 5). Solo se muestra en ese modo.
            if consensus2026Enabled {
                cribadoToggle("DM con daño a órgano blanco", "Retinopatía/neuropatía o riesgo de ulceración ≥ moderado → muy alto RCV (Consenso 2026)", isOn: $patient.hasDMTargetOrganDamage)
            }

            Toggle("Sintomática con baja de peso no intencionada", isOn: $patient.hasWeightLossOrSymptoms)
                .font(.subheadline)
            Text("Baja de peso y/o HbA1c >10% → columna C (Insulina basal + MET).")
                .font(.caption).foregroundStyle(.secondary).padding(.leading)

            Toggle("Ingresar HbA1c", isOn: Binding(
                get: { patient.hba1c != nil },
                set: { patient.hba1c = $0 ? 7.5 : nil }
            ))
            .font(.subheadline)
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
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            if let subtitle {
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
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
