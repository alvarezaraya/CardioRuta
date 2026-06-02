import SwiftUI

// MARK: - Vista de conducta clínica integrada (todos los módulos)

struct ConductView: View {
    let patient: Patient
    let riskResult: RiskResult

    private var htaConduct: HTAConduct? {
        HypertensionProtocol.shared.evaluate(patient: patient, riskResult: riskResult)
    }
    private var dyslipidemiaConduct: DyslipidemiaConduct {
        DyslipidemiaModule.shared.evaluate(patient: patient, riskResult: riskResult)
    }
    private var diabetesConduct: DiabetesConduct? {
        DiabetesModule.shared.evaluate(patient: patient, riskResult: riskResult)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Módulo 1 — Conducta general
            generalConductCard

            // Módulo 2 — HTA
            if let hta = htaConduct {
                HTAConductCard(conduct: hta)
            }

            // Módulo 3 — Dislipidemia
            DyslipidemiaConductCard(conduct: dyslipidemiaConduct)

            // Módulo 4 — DM2
            if let dm = diabetesConduct {
                DiabetesConductCard(conduct: dm)
            }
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
        if riskResult.category >= .alto {
            recs.append("Farmacoterapia indicada — revisar módulos específicos.")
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
        }
    }
}

// MARK: - Tarjeta HTA

private struct HTAConductCard: View {
    let conduct: HTAConduct

    var body: some View {
        ConductCard(title: "Módulo HTA — Vía Clínica MINSAL", icon: "waveform.path.ecg") {
            VStack(alignment: .leading, spacing: 10) {

                // Exclusiones — "NO APLICA A:"
                if !conduct.applies {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Vía clínica NO aplica a este paciente", systemImage: "xmark.octagon.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                        ForEach(conduct.exclusionReasons, id: \.self) { reason in
                            BulletRow(text: reason, color: .red)
                        }
                        Text("Maneje según la condición específica del paciente o derive al nivel correspondiente.")
                            .font(.caption).foregroundStyle(.red)
                    }
                    .padding(8)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    Divider()
                }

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
                    HTAStepRow(step: step, dimmed: !conduct.applies)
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

                if !conduct.notes.isEmpty {
                    Divider()
                    ForEach(conduct.notes, id: \.self) { note in
                        BulletRow(text: note, color: .orange)
                    }
                }

                SourceFooter(text: "FUENTE: Vía Clínica de Hipertensión Arterial — MINSAL / HEARTS Chile (RCV según OT PSCV 2017)")
            }
        }
    }
}

private struct HTAStepRow: View {
    let step: HTATreatmentStep
    let dimmed: Bool
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(step.number)")
                .font(.headline)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            VStack(alignment: .leading, spacing: 2) {
                Text(step.regimen).font(.footnote.weight(.semibold))
                Text(step.detail).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .opacity(dimmed ? 0.4 : 1.0)
        .padding(.vertical, 2)
    }
}

// MARK: - Tarjeta Dislipidemia

private struct DyslipidemiaConductCard: View {
    let conduct: DyslipidemiaConduct

    var body: some View {
        ConductCard(title: "Módulo Dislipidemia", icon: "drop.fill") {
            VStack(alignment: .leading, spacing: 10) {
                InfoRow(label: "Meta LDL-C", value: conduct.ldlTarget)
                InfoRow(label: "Intensidad estatina", value: conduct.statinIntensity.rawValue)
                if let statin = conduct.recommendedStatin {
                    InfoRow(label: "Estatina sugerida", value: statin)
                }
                Divider()
                ForEach(conduct.notes, id: \.self) { note in
                    BulletRow(text: note, color: .orange)
                }
                SourceFooter(text: "FUENTE: Requiere decisión del autor — ver PLAN §3 [Marco GES vs ESC/EAS 2025]")
            }
        }
    }
}

// MARK: - Tarjeta DM2

private struct DiabetesConductCard: View {
    let conduct: DiabetesConduct

    var body: some View {
        ConductCard(title: "Módulo DM2", icon: "cross.case") {
            VStack(alignment: .leading, spacing: 10) {
                InfoRow(label: "Meta HbA1c", value: conduct.hba1cTarget)
                InfoRow(label: "Paso del algoritmo", value: "Paso \(conduct.algorithmStep)")

                Divider()
                Text("Fármacos recomendados")
                    .font(.subheadline.weight(.semibold))
                ForEach(conduct.recommendedDrugs) { drug in
                    DrugRow(drug: drug)
                }

                if !conduct.ckdConsiderations.isEmpty {
                    Divider()
                    Text("Consideraciones ERC")
                        .font(.subheadline.weight(.semibold))
                    ForEach(conduct.ckdConsiderations, id: \.self) { note in
                        BulletRow(text: note, color: .purple)
                    }
                }

                if !conduct.monitoringRecommendations.isEmpty {
                    Divider()
                    Text("Monitorización")
                        .font(.subheadline.weight(.semibold))
                    ForEach(conduct.monitoringRecommendations, id: \.self) { note in
                        BulletRow(text: note)
                    }
                }

                SourceFooter(text: "FUENTE: Vía Clínica DM2 MINSAL; Vía Clínica ERC MINSAL")
            }
        }
    }
}

// MARK: - Componentes reutilizables

struct ConductCard<Content: View>: View {
    let title: String
    let icon: String
    let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
            content()
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .top) {
            Text(label).font(.footnote).foregroundStyle(.secondary).frame(width: 140, alignment: .leading)
            Text(value).font(.footnote.weight(.medium)).multilineTextAlignment(.leading)
            Spacer()
        }
    }
}

private struct DrugRow: View {
    let drug: DrugRecommendation
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(drug.drugName).font(.footnote.weight(.semibold))
                if drug.isPreferred {
                    Text("PREFERIDO")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
            Text("\(drug.doseRange) — \(drug.frequency)").font(.caption).foregroundStyle(.secondary)
            if let notes = drug.notes {
                Text(notes).font(.caption2).foregroundStyle(.orange)
            }
        }
        .padding(.leading, 8)
        .padding(.vertical, 2)
    }
}

private struct BulletRow: View {
    let text: String
    var color: Color = .primary
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Circle().fill(color).frame(width: 5, height: 5).padding(.top, 6)
            Text(text).font(.footnote).foregroundStyle(color == .primary ? Color.primary : color)
        }
    }
}

private struct ReferralBanner: View {
    let reason: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "arrow.up.right.circle.fill").foregroundStyle(.red)
            Text("Derivación indicada: \(reason)").font(.caption).foregroundStyle(.red)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct SourceFooter: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 9))
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
    }
}

#Preview {
    ScrollView {
        ConductView(patient: Patient(), riskResult: .fromTable(percent: 22))
            .padding()
    }
}
