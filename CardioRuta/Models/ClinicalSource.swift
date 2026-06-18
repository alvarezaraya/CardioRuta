import Foundation

// MARK: - Fuente clínica oficial (cita navegable)
// Datos puros, sin lógica clínica: el texto de la cita y la URL pública canónica del
// documento oficial de MINSAL/OPS que respalda cada vía o calculadora.
//
// La regla del proyecto exige que cada valor clínico tenga su `// FUENTE:`. Este tipo
// lleva esa misma cita a la UI y, además, la hace NAVEGABLE: cada tarjeta de conducta y
// cada calculadora enlaza al documento que la respalda. Es el requisito de la App Store
// (directriz 1.4.1 — Safety/Physical Harm): "include citations … such as links to those
// sources … easy for the user to find".
//
// Las URLs son páginas/PDF oficiales y estables del Ministerio de Salud (redcronicas.minsal.cl)
// y de la OPS (paho.org). Si el documento de origen se reemplaza por una versión más nueva,
// actualizar aquí la URL (único punto de cambio).
struct ClinicalSource: Identifiable, Hashable {
    let id: String
    /// Texto de la cita tal como se muestra ("Vía Clínica de Hipertensión Arterial — MINSAL/HEARTS Chile").
    let citation: String
    /// Emisor del documento, para la lista de referencias ("MINSAL · RedCrónicas").
    let publisher: String
    /// URL pública del documento oficial.
    let url: URL

    private init(id: String, citation: String, publisher: String, urlString: String) {
        self.id = id
        self.citation = citation
        self.publisher = publisher
        // Constantes oficiales verificadas en tiempo de compilación: el force-unwrap es seguro.
        self.url = URL(string: urlString)!
    }
}

// MARK: - Catálogo oficial

extension ClinicalSource {
    /// Estratificación de RCV: Orientación Técnica PSCV 2017 (incluye Framingham-Chile, Anexo 9).
    static let pscv = ClinicalSource(
        id: "pscv",
        citation: "Orientación Técnica Programa de Salud Cardiovascular (PSCV) 2017 — MINSAL. Incluye las tablas de Framingham-Chile (Anexo 9).",
        publisher: "MINSAL · RedCrónicas (2017)",
        urlString: "https://redcronicas.minsal.cl/wp-content/uploads/2017/08/OT-PROGRAMA-DE-SALUD-CARDIOVASCULAR_05.pdf"
    )

    /// Vía clínica de Hipertensión Arterial (HEARTS Chile, alojada por OPS).
    static let hta = ClinicalSource(
        id: "hta",
        citation: "Vía Clínica Hipertensión Arterial — MINSAL / HEARTS Chile (OPS).",
        publisher: "OPS/OMS · HEARTS Chile",
        urlString: "https://www.paho.org/es/documentos/clinica-chile"
    )

    /// Vía clínica de Diabetes Mellitus tipo 2 para la APS.
    static let dm2 = ClinicalSource(
        id: "dm2",
        citation: "Vía Clínica Diabetes Mellitus tipo 2 — MINSAL.",
        publisher: "MINSAL · RedCrónicas",
        urlString: "https://redcronicas.minsal.cl/temas-de-salud/diabetes-2/"
    )

    /// Vía clínica de Enfermedad Renal Crónica (estratificación KDIGO).
    static let erc = ClinicalSource(
        id: "erc",
        citation: "Vía Clínica Enfermedad Renal Crónica (ERC) — MINSAL.",
        publisher: "MINSAL · RedCrónicas",
        urlString: "https://redcronicas.minsal.cl/via-clinica-enfermedad-renal-cronica-erc/"
    )

    /// Calculadora HEARTS/OPS (tablas WHO/ISH 2019, región Sur de las Américas).
    static let hearts = ClinicalSource(
        id: "hearts",
        citation: "HEARTS en las Américas — OPS/OMS. Tablas de riesgo WHO/ISH 2019 (región Sur de las Américas).",
        publisher: "OPS/OMS (PAHO)",
        urlString: "https://www.paho.org/es/hearts-americas"
    )

    /// Consenso de Expertos 2026 — modelo de RCV en 4 categorías (estimación por modelo OMS).
    // NOTA: el Resumen Ejecutivo 2026 aún no tiene URL pública estable indexada; se enlaza a la
    // página oficial del PSCV en RedCrónicas (donde se aloja). Reemplazar por la URL del PDF
    // cuando se publique — este es el único punto de cambio.
    static let consenso2026 = ClinicalSource(
        id: "consenso2026",
        citation: "Consenso de Expertos: Enfoque de Riesgo para la Prevención de Enfermedades Cardiovasculares y Cerebrovasculares 2026 (Resumen Ejecutivo) — MINSAL.",
        publisher: "MINSAL · Depto. de Enfermedades No Transmisibles (2026)",
        urlString: "https://redcronicas.minsal.cl/programa-de-salud-cardiovascular/"
    )

    /// Catálogo completo para la sección "Fuentes y referencias".
    static let all: [ClinicalSource] = [pscv, hta, dm2, erc, hearts, consenso2026]
}
