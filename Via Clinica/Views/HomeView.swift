import SwiftUI

struct HomeView: View {
    @State private var showingCalculator = false
    @State private var showingAbout = false
    @State private var showingHEARTS = false
    @State private var mode: EvalMode = .pscv

    private enum EvalMode { case pscv, hearts }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    identityHeader
                    modeSelectorCard
                    modeContent
                    aboutButton
                    disclaimerFooter
                }
                .padding(.horizontal, 20)
                .animation(.easeInOut(duration: 0.18), value: mode)
            }
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showingCalculator) {
                InputFlowView()
            }
            .sheet(isPresented: $showingHEARTS) {
                HEARTSCalculatorView()
            }
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
        }
    }

    // MARK: - Cabecera de identidad

    private var identityHeader: some View {
        VStack(spacing: 8) {
            Image(systemName: "heart.text.clipboard")
                .font(.system(size: 48))
                .foregroundStyle(.red)
            Text("Vía Clínica PSCV")
                .font(.title.bold())
            Text("Apoyo a la decisión clínica en APS · Chile")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    // MARK: - Selector de modo (prominente)

    private var modeSelectorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Criterios de evaluación")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            HStack(spacing: 10) {
                ModeButton(
                    selected: mode == .pscv,
                    icon: "list.clipboard.fill",
                    title: "PSCV",
                    subtitle: "Vías clínicas\nMINSAL · HEARTS"
                ) { mode = .pscv }

                ModeButton(
                    selected: mode == .hearts,
                    icon: "globe.americas.fill",
                    title: "HEARTS",
                    subtitle: "Calculadora RCV\nOPS · Chile"
                ) { mode = .hearts }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Contenido según modo

    @ViewBuilder
    private var modeContent: some View {
        if mode == .pscv {
            pscvContent
        } else {
            heartsContent
        }
    }

    // MARK: Modo PSCV

    private var pscvContent: some View {
        VStack(spacing: 16) {
            InfoCard {
                Text("Reúne las tres vías clínicas oficiales (MINSAL / HEARTS) para la atención cardiovascular en APS:")
                    .font(.subheadline)
                PathwayRow(icon: "waveform.path.ecg", color: .pink,  title: "Hipertensión arterial")
                PathwayRow(icon: "cross.case",        color: .teal,  title: "Diabetes mellitus tipo 2")
                PathwayRow(icon: "drop.fill",         color: .indigo, title: "Enfermedad renal crónica")
            }

            InfoCard {
                Text("Cómo funciona").font(.headline)
                HowItWorksStep(number: 1, text: "Ingresas los datos del paciente paso a paso.")
                HowItWorksStep(number: 2, text: "Detecta primero las condiciones de riesgo alto automático: si las hay, entrega el resultado de inmediato.")
                HowItWorksStep(number: 3, text: "Muestra metas, fármacos, seguimiento y criterios de derivación de cada vía.")
            }

            Button { showingCalculator = true } label: {
                Label("Evaluar paciente", systemImage: "stethoscope")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: Modo HEARTS

    private var heartsContent: some View {
        VStack(spacing: 16) {
            InfoCard {
                Label("Calculadora HEARTS · OPS / Chile", systemImage: "globe.americas.fill")
                    .font(.headline).foregroundStyle(.blue)

                Text("Herramienta oficial de la OPS para estimar el riesgo cardiovascular a 10 años con tablas adaptadas a Chile. Usa edad, sexo, tabaquismo, presión arterial sistólica y colesterol total.")
                    .font(.subheadline)
            }

            InfoCard {
                Text("Cuándo usar cada criterio").font(.headline)

                ComparisonRow(
                    icon: "list.clipboard.fill",
                    color: .accentColor,
                    title: "PSCV · Vías clínicas",
                    text: "Conducta farmacológica y seguimiento en HTA, DM2 y ERC según protocolo MINSAL. Incluye pesquisa de condiciones de riesgo alto automático."
                )
                ComparisonRow(
                    icon: "globe.americas.fill",
                    color: .blue,
                    title: "HEARTS · Calculadora OPS",
                    text: "Estratificación numérica del RCV a 10 años cuando no hay condición de riesgo alto automático y se necesita la probabilidad exacta."
                )
            }

            Button { showingHEARTS = true } label: {
                Label("Calcular RCV HEARTS", systemImage: "globe.americas.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: - Pie

    private var aboutButton: some View {
        Button { showingAbout = true } label: {
            Label("Acerca de y fuentes", systemImage: "info.circle")
                .font(.subheadline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.secondarySystemBackground))
                .foregroundStyle(.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private var disclaimerFooter: some View {
        Text("Herramienta de apoyo clínico. No reemplaza el juicio del profesional ni la consulta presencial.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.bottom, 24)
    }
}

// MARK: - Componentes de la portada

private struct ModeButton: View {
    let selected: Bool
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundStyle(selected ? .white : .secondary)
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(selected ? .white : .primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(selected ? .white.opacity(0.85) : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(selected ? Color.accentColor : Color(.tertiarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

private struct InfoCard<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct PathwayRow: View {
    let icon: String
    let color: Color
    let title: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(title).font(.subheadline.weight(.medium))
            Spacer()
        }
    }
}

private struct HowItWorksStep: View {
    let number: Int
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.accentColor))
            Text(text).font(.subheadline)
            Spacer(minLength: 0)
        }
    }
}

private struct ComparisonRow: View {
    let icon: String
    let color: Color
    let title: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.footnote.weight(.semibold))
                Text(text).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    HomeView()
}
