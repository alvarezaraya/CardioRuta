import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // MARK: Descripción
                Section {
                    Text("Vía Clínica PSCV es una herramienta de apoyo a la decisión clínica para el equipo de Atención Primaria de Salud, alineada con el Programa de Salud Cardiovascular (PSCV) de Chile y la estrategia HEARTS en las Américas (OPS/OMS).")
                        .font(.footnote)
                } header: {
                    Text("Acerca de la app")
                }

                // MARK: Fuentes clínicas
                Section {
                    SourceRow(
                        title: "Motor de riesgo CV",
                        detail: "Tablas OMS 2019 (WHO CVD risk charts, Lancet Glob Health 2019). Región AMR-B / \"Sur\" (incluye Chile). Las mismas utilizadas en CardioCal (OPS).",
                        status: "⚠️ Tablas pendientes de extracción desde fuente primaria"
                    )
                    SourceRow(
                        title: "Tratamiento HTA",
                        detail: "Vía Clínica de Hipertensión Arterial — Para personal de salud (MINSAL / HEARTS Chile). Algoritmo escalonado Losartán + Amlodipino + Hidroclorotiazida, metas por grupo y criterios de exclusión transcritos del documento oficial.",
                        status: "Implementado fielmente desde el documento chileno"
                    )
                    SourceRow(
                        title: "Categorías de riesgo",
                        detail: "Orientación Técnica PSCV 2017 (MINSAL); 3 niveles: Bajo / Moderado / Alto (RCV alto = puntaje ≥10%).",
                        status: "⚠️ Cortes porcentuales a confirmar en OT PSCV actualizada"
                    )
                    SourceRow(
                        title: "Dislipidemia",
                        detail: "Marco chileno GES + referencias ESC/EAS 2025.",
                        status: "⚠️ Requiere decisión del autor (GES vs ESC/EAS 2025) — módulo en desarrollo"
                    )
                    SourceRow(
                        title: "DM2 y ERC",
                        detail: "Vía Clínica DM2 MINSAL (con SGLT2i/GLP-1 RA para beneficio cardiorrenal). Vía Clínica ERC MINSAL (ajustes farmacológicos por eGFR, criterios de derivación a nefrología).",
                        status: "Estructura implementada — fármacos y dosis a confirmar en documentos fuente"
                    )
                } header: {
                    Text("Fuentes clínicas")
                }

                // MARK: Notas metodológicas
                Section {
                    Text("Las tablas OMS 2019 estiman riesgo CV GLOBAL (IAM + AVC + muerte CV), no riesgo coronario aislado. No son intercambiables con las tablas históricas Framingham-Icaza 2009 usadas en el PSCV tradicional.")
                        .font(.footnote)
                    Text("Ciertas condiciones determinan Riesgo Alto independientemente de la tabla (ECV establecida, DM2 con daño de órgano blanco, ERC avanzada). El motor aplica estos overrides antes de consultar la tabla.")
                        .font(.footnote)
                } header: {
                    Text("Notas metodológicas")
                }

                // MARK: Versión
                Section {
                    LabeledContent("Versión de la app", value: "0.1.0-alpha")
                    LabeledContent("Tablas OMS 2019", value: "PENDIENTE — requiere extracción")
                    LabeledContent("Protocolo HTA", value: "Vía Clínica HTA MINSAL/HEARTS")
                    LabeledContent("Vía Clínica DM2", value: "MINSAL (actualizada con SGLT2i)")
                    LabeledContent("Vía Clínica ERC", value: "MINSAL")
                } header: {
                    Text("Versión del contenido clínico")
                }

                // MARK: Disclaimer legal
                Section {
                    Text("Esta aplicación es una herramienta de APOYO a la decisión clínica para profesionales de salud. NO reemplaza el juicio clínico del médico u otro profesional tratante, ni la consulta médica presencial. NO es una guía de automedicación para pacientes. La responsabilidad de las decisiones clínicas recae exclusivamente en el profesional de salud. El contenido clínico fue desarrollado con base en documentos oficiales de MINSAL y OPS, pero debe ser verificado por el usuario antes de su uso en la práctica.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Descargo de responsabilidad")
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
}

private struct SourceRow: View {
    let title: String
    let detail: String
    let status: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.footnote.weight(.semibold))
            Text(detail).font(.caption).foregroundStyle(.secondary)
            Text(status).font(.caption2).foregroundStyle(status.hasPrefix("⚠️") ? .orange : .green)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    AboutView()
}
