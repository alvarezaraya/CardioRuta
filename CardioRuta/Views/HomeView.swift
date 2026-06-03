import SwiftUI

struct HomeView: View {
    @State private var isHEARTS = false            // false = PSCV · true = HEARTS
    @State private var showingCalculator = false   // InputFlowView (vías clínicas)
    @State private var showingHEARTS = false       // HEARTSCalculatorView
    @State private var showingAbout = false

    // MARK: - Colores dependientes del modo

    /// En HEARTS el fondo es rojo fijo (no adapta al tema del sistema); en PSCV se usan
    /// colores semánticos de UIKit para que adapten correctamente a modo oscuro.
    private var background: Color { isHEARTS ? Color.red : Color(.systemBackground) }
    private var foreground: Color { isHEARTS ? .white : Color(.label) }
    private var secondaryForeground: Color { isHEARTS ? Color.white.opacity(0.85) : Color(.secondaryLabel) }

    var body: some View {
        NavigationStack {
            ZStack {
                background
                    .ignoresSafeArea()

                content
            }
            .animation(.easeInOut(duration: 0.3), value: isHEARTS)
            .overlay(alignment: .topLeading) { infoButton }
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

    // MARK: - Botón de información (esquina superior izquierda)

    private var infoButton: some View {
        Button { showingAbout = true } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(foreground)
                .padding(12)
        }
        .accessibilityLabel("Acerca de y fuentes")
    }

    // MARK: - Contenido central

    private var content: some View {
        VStack(spacing: 0) {
            Spacer()

            // Identidad
            Image(systemName: "heart.text.clipboard")
                .font(.system(size: 52))
                .foregroundStyle(isHEARTS ? .white : .red)
            Text("CardioRuta")
                .font(.largeTitle.bold())
                .foregroundStyle(foreground)
                .padding(.top, 12)
            Text("Apoyo a la decisión clínica · APS Chile")
                .font(.subheadline)
                .foregroundStyle(secondaryForeground)
                .multilineTextAlignment(.center)
                .padding(.top, 2)

            Spacer()

            // Switch central y prominente
            modeSwitch
                .padding(.horizontal, 32)

            Spacer()

            // Acción principal según el modo
            primaryButton
                .padding(.horizontal, 32)

            Spacer()

            disclaimerFooter
                .padding(.horizontal, 32)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Switch de modo

    private var modeSwitch: some View {
        VStack(spacing: 14) {
            HStack(spacing: 18) {
                Text("PSCV")
                    .font(.headline)
                    .foregroundStyle(isHEARTS ? secondaryForeground : foreground)

                Toggle("", isOn: $isHEARTS)
                    .labelsHidden()
                    // Switch con el color contrario al fondo: rojo en PSCV, blanco en HEARTS.
                    // La perilla usa el color opuesto a la pista para quedar siempre visible.
                    .toggleStyle(ContraryToggleStyle(
                        trackColor: isHEARTS ? .white : .red,
                        knobColor: isHEARTS ? .red : .white
                    ))
                    .accessibilityLabel("Cambiar entre PSCV y HEARTS")

                Text("HEARTS")
                    .font(.headline)
                    .foregroundStyle(isHEARTS ? foreground : secondaryForeground)
            }

            Text(isHEARTS
                 ? "Calculadora de riesgo CV a 10 años · OPS"
                 : "Vías clínicas MINSAL · HTA, DM2 y ERC")
                .font(.footnote)
                .foregroundStyle(secondaryForeground)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Botón de acción principal

    private var primaryButton: some View {
        Button {
            if isHEARTS { showingHEARTS = true } else { showingCalculator = true }
        } label: {
            Label(isHEARTS ? "Calcular RCV HEARTS" : "Evaluar paciente",
                  systemImage: isHEARTS ? "globe.americas.fill" : "stethoscope")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                // Botón invertido respecto al fondo para máximo contraste.
                .background(isHEARTS ? Color.white : Color.red)
                .foregroundStyle(isHEARTS ? Color.red : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Pie

    private var disclaimerFooter: some View {
        Text("Herramienta de apoyo clínico. No reemplaza el juicio del profesional ni la consulta presencial.")
            .font(.caption2)
            .foregroundStyle(secondaryForeground)
            .multilineTextAlignment(.center)
    }
}

// MARK: - Estilo de switch con colores controlados

/// Réplica del switch estándar de iOS (pista 51×31, perilla 27) con colores de
/// pista y perilla controlados, para que el switch adopte el color contrario al
/// fondo en ambos estados (encendido y apagado) manteniendo siempre el contraste.
private struct ContraryToggleStyle: ToggleStyle {
    let trackColor: Color
    let knobColor: Color

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(trackColor)
                    .frame(width: 51, height: 31)
                Circle()
                    .fill(knobColor)
                    .frame(width: 27, height: 27)
                    .shadow(color: .black.opacity(0.15), radius: 1, y: 1)
                    .padding(2)
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: configuration.isOn)
    }
}

#Preview {
    HomeView()
}
