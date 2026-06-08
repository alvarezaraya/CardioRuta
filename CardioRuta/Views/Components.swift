import SwiftUI

// MARK: - Componentes de UI reutilizables (tarjetas de conducta y flujo de ingreso)

/// Tarjeta contenedora de un módulo clínico, con título e ícono.
struct ConductCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.headline)
            content()
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// Fila etiqueta–valor.
struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .top) {
            Text(label).font(.footnote).foregroundStyle(.secondary)
                .frame(width: 140, alignment: .leading)
            Text(value).font(.footnote.weight(.medium)).multilineTextAlignment(.leading)
            Spacer()
        }
    }
}

/// Ítem con viñeta de color.
struct BulletRow: View {
    let text: String
    var color: Color = .primary
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Circle().fill(color).frame(width: 5, height: 5).padding(.top, 6)
            Text(text).font(.footnote).foregroundStyle(color)
        }
    }
}

/// Escalón numerado de un algoritmo (HTA / DM2).
struct StepRow: View {
    let number: Int
    let regimen: String
    let detail: String
    var dimmed: Bool = false
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.headline)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            VStack(alignment: .leading, spacing: 2) {
                Text(regimen).font(.footnote.weight(.semibold))
                Text(detail).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .opacity(dimmed ? 0.4 : 1.0)
        .padding(.vertical, 2)
    }
}

/// Lista colapsable de ítems (seguimiento, derivación, MEV…).
struct CollapsibleList: View {
    let title: String
    let items: [String]
    var color: Color = .primary
    var body: some View {
        DisclosureGroup(title) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.self) { BulletRow(text: $0, color: color) }
            }
            .padding(.top, 4)
        }
        .font(.subheadline)
    }
}

/// Banner de criterios de exclusión ("NO APLICA"), con pie de aviso opcional.
struct ExclusionBanner: View {
    let title: String
    let reasons: [String]
    var footer: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: "xmark.octagon.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.red)
            ForEach(reasons, id: \.self) { BulletRow(text: $0, color: .red) }
            if let footer {
                Text(footer).font(.caption).foregroundStyle(.red)
            }
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Banner prominente para cuando una vía clínica no cumple criterios (no es una exclusión,
/// sino que el paciente no califica para esa vía). Tono ámbar, con detalle opcional de contexto.
struct CriteriaNotMetBanner: View {
    let title: String
    let message: String
    var detail: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
            Text(message).font(.caption).foregroundStyle(.secondary)
            if !detail.isEmpty {
                Divider()
                ForEach(detail, id: \.self) { BulletRow(text: $0, color: .orange) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Banner de derivación.
struct ReferralBanner: View {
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

/// Bloque de notas al pie de una tarjeta de conducta (viñetas naranjas).
/// No renderiza nada si la lista viene vacía.
struct NotesBlock: View {
    let notes: [String]
    var body: some View {
        if !notes.isEmpty {
            Divider()
            ForEach(notes, id: \.self) { BulletRow(text: $0, color: .orange) }
        }
    }
}

/// Pie de tarjeta con la cita de la fuente clínica, NAVEGABLE: enlaza al documento
/// oficial de MINSAL/OPS que respalda la conducta (requisito App Store, directriz 1.4.1).
struct SourceFooter: View {
    let source: ClinicalSource
    var body: some View {
        Link(destination: source.url) {
            HStack(alignment: .top, spacing: 4) {
                Image(systemName: "doc.text.magnifyingglass")
                Text("FUENTE: \(source.citation)")
                    .underline()
                    .multilineTextAlignment(.leading)
                Image(systemName: "arrow.up.right")
            }
            .font(.system(size: 9))
            .foregroundStyle(.tertiary)
            .padding(.top, 4)
        }
        .accessibilityHint("Abre el documento oficial en el navegador")
    }
}
