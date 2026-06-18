import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    /// Modo de cálculo de RCV. Off = marco PSCV 2017 (Framingham-Chile, 3 niveles, comportamiento
    /// histórico). On = Consenso de Expertos 2026 (modelo OMS con laboratorio, 4 categorías y metas
    /// del Paso 4). Persistido como único punto de verdad que leen InputFlowView y RiskResultSection.
    @AppStorage("consensus2026Enabled") private var consensus2026Enabled = false

    var body: some View {
        NavigationStack {
            List {
                // MARK: Cabecera de marca
                Section {
                    brandHeader
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                // MARK: Descripción
                Section {
                    Text("CardioRuta es una herramienta de apoyo a la decisión clínica para el equipo de Atención Primaria de Salud, alineada con el Programa de Salud Cardiovascular (PSCV) de Chile y la estrategia HEARTS en las Américas (OPS/OMS).")
                        .font(.footnote)
                } header: {
                    Text("Acerca de la app")
                }

                // MARK: Método de cálculo de RCV
                Section {
                    Toggle(isOn: $consensus2026Enabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Usar Consenso de Expertos 2026")
                                .font(.subheadline.weight(.medium))
                            Text("RCV en 4 categorías (Bajo/Moderado/Alto/Muy alto), estimación por el modelo OMS con laboratorio y metas del Paso 4.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Link(destination: ClinicalSource.consenso2026.url) {
                        Label("Ver el documento del Consenso 2026", systemImage: "doc.text.fill")
                            .font(.footnote.weight(.medium))
                    }
                } header: {
                    Text("Método de cálculo de RCV")
                } footer: {
                    Text(consensus2026Enabled
                         ? "Activo: la evaluación PSCV usa el Consenso de Expertos 2026 (4 categorías y metas del Paso 4). Las vías clínicas HTA/DM2/ERC no cambian."
                         : "Desactivado: la evaluación usa el marco PSCV 2017 (tablas de Framingham-Chile, 3 niveles).")
                }

                // MARK: Fuentes clínicas
                Section {
                    SourceCard(
                        icon: "list.bullet.clipboard.fill",
                        tint: .blue,
                        title: "Estratificación de RCV",
                        detail: "Orientación Técnica PSCV 2017 (MINSAL). Pesquisa prioritaria de condiciones de riesgo alto automático; en su ausencia, estratificación a 3 niveles (bajo/moderado/alto) con las tablas de Framingham-Chile del Anexo 9 o la calculadora HEARTS/OPS.",
                        reliability: .faithful
                    )
                    SourceCard(
                        icon: "heart.fill",
                        tint: .red,
                        title: "Tratamiento HTA",
                        detail: "Vía Clínica de Hipertensión Arterial (MINSAL / HEARTS Chile). Algoritmo escalonado Losartán + Amlodipino + Hidroclorotiazida, metas por grupo y criterios de exclusión transcritos del documento oficial.",
                        reliability: .faithful
                    )
                    SourceCard(
                        icon: "drop.fill",
                        tint: .indigo,
                        title: "Diabetes Mellitus tipo 2",
                        detail: "Vía Clínica de DM2 para la APS (MINSAL / HEARTS-D). Columnas A/B/C según comorbilidad cardio-renal; fármacos MET, iSGLT2, IDPP4 (Vildagliptina), insulina basal, ATV, AAS y ARA II.",
                        reliability: .faithful
                    )
                    SourceCard(
                        icon: "cross.case.fill",
                        tint: .teal,
                        title: "Enfermedad Renal Crónica",
                        detail: "Vía Clínica de ERC (MINSAL / HEARTS / GES). Estratificación VFGe×RAC (mapa KDIGO), tratamiento base Losartán 50 + Atorvastatina 40, seguimiento y derivación.",
                        reliability: .faithful
                    )
                    SourceCard(
                        icon: "slider.horizontal.3",
                        tint: .pink,
                        title: "Consenso de Expertos 2026 (opcional)",
                        detail: "Modo activable: RCV en 4 categorías (Bajo/Moderado/Alto/Muy alto), pesquisa del Paso 1, estimación por el modelo OMS con laboratorio y metas del Paso 4. Se activa en «Método de cálculo de RCV».",
                        reliability: .faithful
                    )
                } header: {
                    Text("Fuentes clínicas")
                } footer: {
                    Text("La app implementa exclusivamente las tres vías clínicas chilenas vigentes y la Orientación Técnica PSCV 2017 (que incluye las tablas de Framingham-Chile del Anexo 9), junto con la calculadora HEARTS/OPS. No incorpora guías de manejo extranjeras (ESC/EAS, ADA, etc.).")
                }

                // MARK: Fuentes y referencias (enlaces directos a los documentos oficiales)
                Section {
                    ForEach(ClinicalSource.all) { source in
                        Link(destination: source.url) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.blue)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(source.citation)
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Text(source.publisher)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "arrow.up.right")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                } header: {
                    Text("Fuentes y referencias")
                } footer: {
                    Text("Toca cualquier fuente para abrir el documento oficial de MINSAL u OPS/OMS en el navegador. Cada recomendación de la app cita su documento de origen.")
                }

                // MARK: Versión
                Section {
                    LabeledContent("Versión de la app", value: appVersion)
                    LabeledContent("Estratificación RCV", value: "OT PSCV 2017 · HEARTS/OPS")
                    LabeledContent("Protocolo HTA", value: "Vía Clínica HTA MINSAL/HEARTS")
                    LabeledContent("Vía Clínica DM2", value: "MINSAL / HEARTS-D")
                    LabeledContent("Vía Clínica ERC", value: "MINSAL / GES")
                } header: {
                    Text("Versión del contenido clínico")
                }

                // MARK: Reportar problema clínico
                Section {
                    if let url = reportURL {
                        Link(destination: url) {
                            Label("Reportar un problema clínico", systemImage: "exclamationmark.bubble.fill")
                                .font(.footnote.weight(.medium))
                        }
                    }
                } footer: {
                    Text("¿Una dosis, meta o criterio no calza con tu documento oficial? Avísanos para corregirlo.")
                }

                // MARK: Disclaimer legal
                Section {
                    Text("Esta aplicación es una herramienta de APOYO a la decisión clínica para profesionales de salud. NO reemplaza el juicio clínico del médico u otro profesional tratante, ni la consulta médica presencial. NO es una guía de automedicación para pacientes. La responsabilidad de las decisiones clínicas recae exclusivamente en el profesional de salud. El contenido clínico fue desarrollado con base en documentos oficiales de MINSAL y OPS, pero debe ser verificado por el usuario antes de su uso en la práctica.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Descargo de responsabilidad")
                }

                // MARK: Pie de página
                Section {
                    Text("Hecha en Chile 🇨🇱")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .navigationTitle("Acerca de")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    // MARK: - Cabecera de marca

    private var brandHeader: some View {
        VStack(spacing: 10) {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
            Text("CardioRuta")
                .font(.title2.bold())
            Text("Apoyo a la decisión clínica · APS Chile")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("Versión \(appVersion)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Datos del bundle

    /// Versión legible leída del bundle: "1.0 (12)". Evita números hardcodeados.
    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "\(short) (\(build))"
    }

    /// `mailto:` con asunto prellenado que incluye la versión, para contextualizar el reporte.
    private var reportURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = "consultas.alvaraya@icloud.com"
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Reporte CardioRuta v\(appVersion)")
        ]
        return components.url
    }
}

// MARK: - Insignia de confiabilidad

/// Nivel de fidelidad de una vía respecto a su documento oficial. Reemplaza el
/// antiguo `String` mágico por un tipo que controla texto, color e ícono.
private enum Reliability {
    case faithful   // transcrito literal del documento chileno
    case adapted    // adaptación metodológica (aviso)

    var label: String {
        switch self {
        case .faithful: "Transcrito del documento oficial"
        case .adapted:  "Adaptación metodológica"
        }
    }

    var icon: String {
        switch self {
        case .faithful: "checkmark.seal.fill"
        case .adapted:  "exclamationmark.triangle.fill"
        }
    }

    var color: Color {
        switch self {
        case .faithful: .green
        case .adapted:  .orange
        }
    }
}

private struct ReliabilityBadge: View {
    let reliability: Reliability

    var body: some View {
        Label(reliability.label, systemImage: reliability.icon)
            .font(.caption2.weight(.medium))
            .foregroundStyle(reliability.color)
    }
}

// MARK: - Tarjeta de fuente clínica

private struct SourceCard: View {
    let icon: String
    let tint: Color
    let title: String
    let detail: String
    let reliability: Reliability

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.footnote.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
                ReliabilityBadge(reliability: reliability)
                    .padding(.top, 1)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    AboutView()
}
