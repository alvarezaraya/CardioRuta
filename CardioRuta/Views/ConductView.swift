import SwiftUI

// MARK: - Vista de conducta clínica integrada (todos los módulos)

struct ConductView: View {
    let patient: Patient
    let riskResult: RiskResult

    private var htaConduct: HTAConduct? {
        HypertensionProtocol.shared.evaluate(patient: patient, riskResult: riskResult)
    }
    private var diabetesConduct: DiabetesConduct? {
        DiabetesModule.shared.evaluate(patient: patient)
    }
    private var ckdConduct: CKDConduct? {
        CKDModule.shared.evaluate(patient: patient)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Módulo 1 — Conducta general
            generalConductCard

            // Módulo 2 — HTA
            if let hta = htaConduct {
                HTAConductCard(conduct: hta)
            }

            // Módulo 3 — DM2
            if let dm = diabetesConduct {
                DiabetesConductCard(conduct: dm)
            }

            // Módulo 4 — ERC
            if let ckd = ckdConduct {
                CKDConductCard(conduct: ckd)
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
        if riskResult.isHigh {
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
        case .none:
            return "RCV no estratificado. Use la calculadora HEARTS / OT PSCV 2017 para determinar el nivel y la conducta de seguimiento."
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
                    StepRow(number: step.number, regimen: step.regimen, detail: step.detail, dimmed: !conduct.applies)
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

// MARK: - Tarjeta DM2

private struct DiabetesConductCard: View {
    let conduct: DiabetesConduct

    var body: some View {
        ConductCard(title: "Módulo DM2 — Vía Clínica MINSAL", icon: "cross.case") {
            VStack(alignment: .leading, spacing: 10) {

                if !conduct.applies {
                    ExclusionBanner(title: "Protocolo DM2 NO aplica a este paciente",
                                    reasons: conduct.exclusionReasons)
                    Divider()
                }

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
                    StepRow(number: step.number, regimen: step.regimen, detail: step.detail, dimmed: !conduct.applies)
                }

                CollapsibleList(title: "Seguimiento", items: conduct.monitoring, color: .primary)
                CollapsibleList(title: "Derivación inmediata a urgencia", items: conduct.referralImmediate, color: .red)
                CollapsibleList(title: "Derivación a especialista", items: conduct.referralSpecialist, color: .orange)
                CollapsibleList(title: "Estilo de vida y vacunación", items: conduct.lifestyle + conduct.vaccinations, color: .primary)

                if !conduct.notes.isEmpty {
                    Divider()
                    ForEach(conduct.notes, id: \.self) { note in
                        BulletRow(text: note, color: .orange)
                    }
                }

                SourceFooter(text: "FUENTE: Vía Clínica de Diabetes Mellitus tipo 2 para la APS — MINSAL / HEARTS-D")
            }
        }
    }
}

// MARK: - Tarjeta ERC

private struct CKDConductCard: View {
    let conduct: CKDConduct

    var body: some View {
        ConductCard(title: "Módulo ERC — Vía Clínica MINSAL", icon: "drop.fill") {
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

                if !conduct.isCKD {
                    Text("Con los datos ingresados no se confirma ERC. Si no hay otros marcadores, repetir exámenes anualmente.")
                        .font(.caption).foregroundStyle(.secondary)
                        .padding(8)
                        .background(Color(.tertiarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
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

                if !conduct.notes.isEmpty {
                    Divider()
                    ForEach(conduct.notes, id: \.self) { note in
                        BulletRow(text: note, color: .orange)
                    }
                }

                SourceFooter(text: "FUENTE: Vía Clínica de Enfermedad Renal Crónica (ERC) — MINSAL / HEARTS / GES")
            }
        }
    }
}

#Preview {
    ScrollView {
        ConductView(patient: Patient(), riskResult: .autoHigh(reasons: ["Diabetes Mellitus tipo II"]))
            .padding()
    }
}
