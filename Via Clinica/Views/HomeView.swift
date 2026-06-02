import SwiftUI

struct HomeView: View {
    @State private var showingCalculator = false
    @State private var showingAbout = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // MARK: Identidad
                    VStack(spacing: 10) {
                        Image(systemName: "heart.text.clipboard")
                            .font(.system(size: 56))
                            .foregroundStyle(.red)
                        Text("Vía Clínica PSCV")
                            .font(.largeTitle.bold())
                        Text("Apoyo a la decisión clínica en APS · Chile")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    // MARK: Qué hace — las tres vías
                    InfoCard {
                        Text("Reúne las tres vías clínicas oficiales (MINSAL / HEARTS) para la atención cardiovascular en APS:")
                            .font(.subheadline)
                        PathwayRow(icon: "waveform.path.ecg", color: .pink,
                                   title: "Hipertensión arterial")
                        PathwayRow(icon: "cross.case", color: .teal,
                                   title: "Diabetes mellitus tipo 2")
                        PathwayRow(icon: "drop.fill", color: .indigo,
                                   title: "Enfermedad renal crónica")
                    }

                    // MARK: Cómo funciona
                    InfoCard {
                        Text("Cómo funciona")
                            .font(.headline)
                        HowItWorksStep(number: 1,
                                       text: "Ingresas los datos del paciente paso a paso.")
                        HowItWorksStep(number: 2,
                                       text: "Detecta primero las condiciones que indican riesgo alto: si las hay, omite el resto y entrega el riesgo final.")
                        HowItWorksStep(number: 3,
                                       text: "Muestra la conducta de cada vía: metas, fármacos, seguimiento y derivación.")
                    }

                    // MARK: Acciones
                    VStack(spacing: 12) {
                        Button {
                            showingCalculator = true
                        } label: {
                            Label("Evaluar paciente", systemImage: "stethoscope")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        Button {
                            showingAbout = true
                        } label: {
                            Label("Acerca de y fuentes", systemImage: "info.circle")
                                .font(.subheadline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .foregroundStyle(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }

                    // MARK: Disclaimer
                    Text("Herramienta de apoyo clínico. No reemplaza el juicio del profesional ni la consulta presencial.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
            }
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showingCalculator) {
                InputFlowView()
            }
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
        }
    }
}

// MARK: - Subvistas de la portada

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

#Preview {
    HomeView()
}
