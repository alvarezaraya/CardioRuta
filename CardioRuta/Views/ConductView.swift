import SwiftUI

// MARK: - Vista de conducta clínica integrada (todos los módulos)
//
// La portada muestra la conducta general y, al final, un botón "Manejo según vías clínicas"
// que abre una vista con deslizamiento horizontal (paginado) por los módulos HTA / DM2 / ERC.
// Cada tarjeta de módulo, cuando la vía clínica NO aplica o no cumple criterios, oculta todas
// sus recomendaciones específicas y muestra solo una alerta prominente en la parte superior.

struct ConductView: View {
    let patient: Patient
    let riskResult: RiskResult

    @State private var showPathways = false

    private var htaConduct: HTAConduct? {
        HypertensionProtocol.shared.evaluate(patient: patient, riskResult: riskResult)
    }
    private var diabetesConduct: DiabetesConduct? {
        DiabetesModule.shared.evaluate(patient: patient)
    }
    private var ckdConduct: CKDConduct? {
        CKDModule.shared.evaluate(patient: patient)
    }

    private var hasAnyPathway: Bool {
        htaConduct != nil || diabetesConduct != nil || ckdConduct != nil
    }

    var body: some View {
        VStack(spacing: 16) {
            // Módulo 1 — Conducta general
            generalConductCard

            // Acceso a los módulos por vía clínica (deslizamiento horizontal)
            if hasAnyPathway {
                pathwaysButton
            }
        }
        .sheet(isPresented: $showPathways) {
            ClinicalPathwaysPager(
                htaConduct: htaConduct,
                diabetesConduct: diabetesConduct,
                ckdConduct: ckdConduct
            )
        }
    }

    // MARK: - Conducta general por categoría de riesgo

    private var generalConductCard: some View {
        ConductCard(title: "Conducta general", icon: "heart.text.clipboard") {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(lifestyleRecommendations, id: \.self) { rec in
                    BulletRow(text: rec)
                }
                Divider()
                Text(followUpRecommendation)
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var lifestyleRecommendations: [String] {
        var recs = [
            "Consejería en estilos de vida: dieta saludable, actividad física ≥150 min/semana.",
            "Cese del tabaquismo (intervención mínima en cada contacto).",
            "Reducción de ingesta de sodio (<5 g/día de sal).",
            "Reducción del consumo de alcohol."
        ]
        if riskResult.isHigh {
            recs.append("Farmacoterapia indicada — revisar el manejo por vía clínica.")
        }
        return recs
    }

    private var followUpRecommendation: String {
        switch riskResult.category {
        case .bajo:
            return "Control según patologías de base. Reevaluar riesgo en 12 meses o antes si cambian factores."
        case .moderado:
            return "Control en 3-6 meses con intervención intensiva en FRCV. Reevaluar respuesta y farmacoterapia."
        case .alto:
            return "Control en 1-3 meses. Farmacoterapia indicada; metas estrictas por módulo. RCV alto: seguimiento mínimo cada 3 meses (Vía Clínica HTA)."
        case .none:
            return "RCV no estratificado. Use la calculadora HEARTS / OT PSCV 2017 para determinar el nivel y la conducta de seguimiento."
        }
    }

    // MARK: - Botón de acceso a las vías clínicas

    private var pathwaysButton: some View {
        Button {
            showPathways = true
        } label: {
            Label("Manejo según vías clínicas", systemImage: "rectangle.stack.fill")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)   // centra el texto en el botón
                .overlay(alignment: .trailing) {
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding()
                .background(Color.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

// MARK: - Vista paginada de los módulos por vía clínica (deslizamiento horizontal)

private struct ClinicalPathwaysPager: View {
    let htaConduct: HTAConduct?
    let diabetesConduct: DiabetesConduct?
    let ckdConduct: CKDConduct?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TabView {
                if let hta = htaConduct {
                    pathwayPage { HTAConductCard(conduct: hta) }
                }
                if let dm = diabetesConduct {
                    pathwayPage { DiabetesConductCard(conduct: dm) }
                }
                if let ckd = ckdConduct {
                    pathwayPage { CKDConductCard(conduct: ckd) }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .navigationTitle("Manejo según vías clínicas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }

    /// Alto reservado para el índice de páginas (zona inferior donde flotan los puntos).
    private let indicatorZone: CGFloat = 34
    /// Alto de la banda de difuminado, situada por sobre el índice de páginas.
    private let fadeHeight: CGFloat = 36

    @ViewBuilder
    private func pathwayPage<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            content()
                .padding()
                // El contenido termina por sobre el índice; la última línea queda
                // por encima de la banda difuminada.
                .padding(.bottom, indicatorZone + fadeHeight)
        }
        // El contenido se desvanece ANTES de alcanzar los indicadores: banda de
        // difuminado por sobre el índice y, debajo, zona transparente que mantiene
        // limpios los puntos de desplazamiento horizontal.
        .mask {
            VStack(spacing: 0) {
                Rectangle().fill(.black)
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: fadeHeight)
                Color.clear.frame(height: indicatorZone)
            }
        }
    }
}

// MARK: - Tarjeta HTA

private struct HTAConductCard: View {
    let conduct: HTAConduct

    var body: some View {
        ConductCard(title: "Módulo HTA — Vía Clínica MINSAL", icon: "waveform.path.ecg") {
            if !conduct.applies {
                // Vía no aplica → solo la alerta prominente, sin recomendaciones específicas.
                ExclusionBanner(
                    title: "Vía clínica NO aplica a este paciente",
                    reasons: conduct.exclusionReasons,
                    footer: "Maneje según la condición específica del paciente o derive al nivel correspondiente."
                )
            } else {
                applicableBody
            }
        }
    }

    private var applicableBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            InfoRow(label: "Grupo", value: conduct.patientGroup)
            InfoRow(label: "Umbral de inicio", value: conduct.treatmentThreshold)
            InfoRow(label: "Meta de PA", value: conduct.bpTarget)
            if conduct.aspirinIndicated {
                InfoRow(label: "Antiagregación", value: "Ácido acetilsalicílico 100 mg/día")
            }
            if let statin = conduct.statinRecommendation {
                InfoRow(label: "Estatina", value: statin)
            }

            Divider()
            Text("Algoritmo escalonado (reevaluar cada 1 mes)")
                .font(.subheadline.weight(.semibold))
            ForEach(conduct.steps) { step in
                StepRow(number: step.number, regimen: step.regimen, detail: step.detail)
            }
            ReferralBanner(reason: conduct.referralNote)

            Divider()
            InfoRow(label: "Seguimiento", value: conduct.followUp)

            DisclosureGroup("Medidas de estilo de vida y vacunación") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(conduct.lifestyle, id: \.self) { item in
                        BulletRow(text: item)
                    }
                    Divider()
                    ForEach(conduct.vaccinations, id: \.self) { item in
                        BulletRow(text: item, color: .blue)
                    }
                }
                .padding(.top, 4)
            }
            .font(.subheadline)

            NotesBlock(notes: conduct.notes)

            SourceFooter(text: "FUENTE: Vía Clínica de Hipertensión Arterial — MINSAL / HEARTS Chile (RCV según OT PSCV 2017)")
        }
    }
}

// MARK: - Tarjeta DM2

private struct DiabetesConductCard: View {
    let conduct: DiabetesConduct

    var body: some View {
        ConductCard(title: "Módulo DM2 — Vía Clínica MINSAL", icon: "cross.case") {
            if !conduct.applies {
                // Protocolo no aplica → solo la alerta prominente, sin recomendaciones específicas.
                ExclusionBanner(
                    title: "Protocolo DM2 NO aplica a este paciente",
                    reasons: conduct.exclusionReasons,
                    footer: "Maneje según la condición específica del paciente o derive al nivel correspondiente."
                )
            } else {
                applicableBody
            }
        }
    }

    private var applicableBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(conduct.column).font(.footnote.weight(.medium))
            if let profile = conduct.comorbidityProfile {
                InfoRow(label: "Comorbilidad", value: profile)
            }
            Text(conduct.hba1cTargetNote).font(.caption).foregroundStyle(.secondary)

            Divider()
            Text("Protección cardiovascular (desde paso 1)")
                .font(.subheadline.weight(.semibold))
            ForEach(conduct.cvProtection, id: \.self) { line in
                BulletRow(text: line, color: .blue)
            }

            Divider()
            Text("Algoritmo escalonado (reevaluar cada 3 meses)")
                .font(.subheadline.weight(.semibold))
            ForEach(conduct.steps) { step in
                StepRow(number: step.number, regimen: step.regimen, detail: step.detail)
            }

            CollapsibleList(title: "Seguimiento", items: conduct.monitoring, color: .primary)
            CollapsibleList(title: "Derivación inmediata a urgencia", items: conduct.referralImmediate, color: .red)
            CollapsibleList(title: "Derivación a especialista", items: conduct.referralSpecialist, color: .orange)
            CollapsibleList(title: "Estilo de vida y vacunación", items: conduct.lifestyle + conduct.vaccinations, color: .primary)

            NotesBlock(notes: conduct.notes)

            SourceFooter(text: "FUENTE: Vía Clínica de Diabetes Mellitus tipo 2 para la APS — MINSAL / HEARTS-D")
        }
    }
}

// MARK: - Tarjeta ERC

private struct CKDConductCard: View {
    let conduct: CKDConduct

    var body: some View {
        ConductCard(title: "Módulo ERC — Vía Clínica MINSAL", icon: "drop.fill") {
            if !conduct.isCKD {
                // No cumple criterios de ERC → solo la alerta prominente con el estadiaje
                // como contexto, sin metas ni tratamiento específico.
                CriteriaNotMetBanner(
                    title: "No cumple criterios de ERC",
                    message: "Con los datos ingresados no se confirma ERC (VFGe ≥60 y RAC <30). Si no hay otros marcadores, no se considera ERC; repetir exámenes anualmente.",
                    detail: ["VFGe: \(conduct.stageVFG)", "RAC: \(conduct.stageRAC)"]
                )
            } else {
                applicableBody
            }
        }
    }

    private var applicableBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            InfoRow(label: "Estadio VFGe", value: conduct.stageVFG)
            InfoRow(label: "Estadio RAC", value: conduct.stageRAC)
            HStack(alignment: .top) {
                Text("Riesgo de progresión").font(.footnote).foregroundStyle(.secondary)
                    .frame(width: 140, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(conduct.progressionRisk).font(.footnote.weight(.semibold))
                    Text("Color: \(conduct.progressionColorName)").font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }

            Divider()
            Text("Metas (ERC 1-3, tratar en APS)").font(.subheadline.weight(.semibold))
            ForEach(conduct.goals, id: \.self) { goal in
                BulletRow(text: goal)
            }

            Divider()
            Text("Tratamiento").font(.subheadline.weight(.semibold))
            BulletRow(text: conduct.baseTreatment, color: .blue)
            ForEach(conduct.comorbidityTreatment, id: \.self) { line in
                BulletRow(text: line)
            }

            Divider()
            InfoRow(label: "Seguimiento", value: conduct.followUp)

            CollapsibleList(title: "Derivación a especialista", items: conduct.referralSpecialist, color: .orange)
            CollapsibleList(title: "Derivación inmediata a urgencia", items: conduct.referralImmediate, color: .red)
            CollapsibleList(title: "Estilo de vida y vacunación", items: conduct.lifestyle + conduct.vaccinations, color: .primary)

            NotesBlock(notes: conduct.notes)

            SourceFooter(text: "FUENTE: Vía Clínica de Enfermedad Renal Crónica (ERC) — MINSAL / HEARTS / GES")
        }
    }
}

#Preview {
    ScrollView {
        ConductView(patient: Patient(), riskResult: .autoHigh(reasons: ["Diabetes Mellitus tipo II"]))
            .padding()
    }
}
