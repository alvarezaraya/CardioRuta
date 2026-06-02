import SwiftUI

struct HomeView: View {
    @State private var showingCalculator = false
    @State private var showingAbout = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // Logo / identidad
                VStack(spacing: 8) {
                    Image(systemName: "heart.text.clipboard")
                        .font(.system(size: 64))
                        .foregroundStyle(.red)
                    Text("Vía Clínica PSCV")
                        .font(.largeTitle.bold())
                    Text("Apoyo a la decisión clínica en APS")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Disclaimer abreviado
                Text("Herramienta de apoyo clínico — no reemplaza el juicio médico ni la consulta presencial.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()

                // Acciones principales
                VStack(spacing: 16) {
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
                        Label("Acerca de / Fuentes", systemImage: "info.circle")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .foregroundStyle(.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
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

#Preview {
    HomeView()
}
