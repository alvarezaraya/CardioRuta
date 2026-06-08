import SwiftUI

// MARK: - Confirmación de uso profesional (primer inicio)
// Refuerza el posicionamiento de la app ante App Store (directriz 1.4.1): herramienta de
// apoyo a la decisión clínica para PROFESIONALES de salud, no para pacientes ni automedicación,
// que solo cita guías oficiales públicas de MINSAL/OPS. Se muestra hasta que el usuario lo
// confirma; la aceptación se guarda en `UserDefaults` (un booleano, sin datos identificables,
// coherente con el diseño offline de la app).

struct ProfessionalGateView: View {
    /// Acción al confirmar (el contenedor marca la aceptación como persistida).
    let onAccept: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            // Cabecera de marca
            VStack(spacing: 12) {
                Image("AppLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                Text("CardioRuta")
                    .font(.title2.bold())
                Text("Apoyo a la decisión clínica · APS Chile")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, 28)

            // Puntos clave
            VStack(alignment: .leading, spacing: 16) {
                gatePoint(
                    icon: "stethoscope",
                    tint: .blue,
                    title: "Herramienta para profesionales de salud",
                    detail: "Dirigida al equipo de Atención Primaria. No está pensada para pacientes ni como guía de automedicación."
                )
                gatePoint(
                    icon: "brain.head.profile",
                    tint: .indigo,
                    title: "Apoya, no reemplaza el juicio clínico",
                    detail: "No emite diagnósticos ni prescripciones. La decisión clínica recae siempre en el profesional tratante."
                )
                gatePoint(
                    icon: "doc.text.magnifyingglass",
                    tint: .teal,
                    title: "Basada en fuentes oficiales citadas",
                    detail: "Compila y enlaza las guías públicas de MINSAL y OPS/OMS. Cada recomendación cita su documento de origen."
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)

            Spacer(minLength: 24)

            // Confirmación
            VStack(spacing: 14) {
                Button(action: onAccept) {
                    Text("Confirmo que soy profesional de salud")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)

                Text("Al continuar, declaras ser un profesional de salud y entender que esta es una herramienta de apoyo, no un dispositivo de diagnóstico.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .interactiveDismissDisabled(true)
    }

    // MARK: - Helpers

    private func gatePoint(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    ProfessionalGateView(onAccept: {})
}
