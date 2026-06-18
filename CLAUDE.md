# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Qué es esto

App iOS nativa (Swift / SwiftUI) **CardioRuta** de apoyo a la decisión clínica para la
Atención Primaria de Salud (APS) chilena. Implementa **exclusivamente las tres vías clínicas
oficiales de MINSAL/HEARTS**: Hipertensión Arterial (HTA), Diabetes Mellitus tipo 2 (DM2) y
Enfermedad Renal Crónica (ERC), más las dos calculadoras oficiales de riesgo cardiovascular
del país (PSCV/Framingham-Chile y HEARTS/OPS). El autor es médico general (CESFAM María Elena,
Región de Antofagasta).

## Regla clínica que gobierna todo el contenido

**Nada de valores "de memoria".** Cada fármaco, dosis, meta, corte y criterio debe provenir
literalmente de un documento oficial chileno, y el código lo marca con un comentario
`// FUENTE: <documento>`. Las únicas fuentes admitidas son: las tres vías clínicas (HTA, DM2,
ERC), las tablas de **Framingham-Chile del Anexo 9 de la OT PSCV 2017**, la **calculadora
HEARTS/OPS** (tablas WHO/ISH 2019 de la región Sur de las Américas) y el **Consenso de Expertos
2026** (MINSAL, Depto. de Enfermedades No Transmisibles — Resumen Ejecutivo; alimenta el modo
opcional "Consenso 2026", ver más abajo). No se incorpora ninguna guía extranjera fuera de esas
fuentes oficiales (ESC/EAS, ADA, etc.) ni fármacos fuera de los que nombra cada vía. Si una vía
dice "meta individualizada", no inventar una cifra (p. ej. la meta de HbA1c en DM2 de la vía
clínica es "individualizada", **no** `<7%`; las metas del Paso 4 del Consenso 2026 son una fuente
distinta y deben citarse literalmente de ese documento, no asumirse de guías ESC/EAS).

Los PDFs/fuentes viven fuera del repo, en las carpetas Downloads del autor
(`clinica-hipertension-chile.pdf`, `clinica-diabetes-mellitus-tipo-2-chile.pdf`,
`Vía-Clinica-ERC_version-FINAL_.pdf`, la OT PSCV 2017 con el Anexo 9, y el JS de la app oficial
HEARTS/OPS). Si vas a modificar lógica clínica y no tienes la fuente a la vista, pídela antes
de escribir valores.

## Build / test

No hay toolchain de iOS para build completo en este entorno; **el autor compila y depura en
Xcode**. Para verificar el trabajo aquí se usan dos niveles:

```bash
# Type-check de toda la lógica clínica (lo más fiable sin SDK de iOS):
cd CardioRuta && swiftc -typecheck -sdk "$(xcrun --show-sdk-path --sdk macosx)" Models/*.swift Engine/*.swift

# Parse de sintaxis de las vistas SwiftUI (usan APIs iOS-only → no type-check en macOS):
cd CardioRuta && for f in Views/*.swift; do swiftc -parse "$f"; done
```

Salida vacía = OK. Haz **ambos** antes de dar por terminado un cambio.

El proyecto Xcode usa **PBXFileSystemSynchronizedRootGroup**: Xcode toma automáticamente los
archivos `.swift` que crees o borres dentro de `CardioRuta/` — **no** edites
`project.pbxproj` al agregar o eliminar archivos.

Tests: target `CardioRutaTests` (XCTest), se corren desde Xcode (⌘U). `RiskCalculatorTests`
cubre la pesquisa de riesgo alto y `PSCVCalculatorTests` la calculadora Framingham-Chile; ambos
son deterministas y no dependen de datos externos.

## Arquitectura

Separación estricta **datos clínicos → motor → vista**, con tres capas:

- `Models/` — structs de datos puros, sin lógica clínica.
  - `Patient.swift`: única estructura de entrada. No se persiste (diseño offline, sin datos
    identificables). Cada campo está etiquetado por la vía o el paso que lo consume; si un
    campo deja de alimentar lógica, se elimina (no hay datos "por si acaso").
  - `RiskCategory.swift`: enum de 3 niveles **bajo / moderado / alto** (no existe "muy alto";
    decisión del autor alineada a OT PSCV 2017). Trae color de semáforo + nombre textual
    (accesibilidad: nunca depender solo del color).
  - `RiskResult.swift`: salida de `RiskCalculator` (`category` es opcional: `nil` = no
    estratificado). `Conduct.swift`: las tres conductas (`HTAConduct`, `DiabetesConduct`,
    `CKDConduct`) más `TreatmentStep` (un escalón de algoritmo, compartido por HTA y DM2).
  - `ClinicalSource.swift`: catálogo único de las fuentes oficiales (PSCV, HTA, DM2, ERC,
    HEARTS/OPS) con su cita y la **URL pública canónica** del documento. Cada `SourceFooter`
    y la sección "Fuentes y referencias" de `AboutView` enlazan aquí → las citas son
    **navegables** (requisito App Store, directriz 1.4.1). Único punto donde cambiar una URL.

- `Engine/` — un singleton por módulo, toda la lógica clínica vive aquí.
  - `RiskCalculator.swift`: **pesquisa prioritaria**. Detecta condiciones que por sí solas
    determinan Riesgo Alto (ECV establecida, IAM, DM2, ERC avanzada con VFGe < umbral por edad
    [<45 ≥65a / <60 <65a] o RAC ≥30, HTA refractaria, dislipidemia severa Col-LDL >190). La IC
    **no** es criterio independiente de RCV alto (solo excluye la vía HTA). Si hay alguna →
    devuelve `RiskResult.autoHigh` y se **omiten los demás indicadores**. Si no hay → estima por
    Framingham (`RiskResult.estimated`) o `RiskResult.undetermined` cuando faltan datos o la edad
    está fuera de 35-74.
  - `HypertensionProtocol.swift`: algoritmo escalonado fijo (Losartán+Amlodipino+HCT),
    3 grupos (solo HTA / HTA+DM o ERC / HTA+ECV) con sus metas, AAS y estatinas, umbral de
    inicio, exclusiones "NO APLICA", seguimiento por RCV, MEV y vacunación.
  - `DiabetesModule.swift`: selecciona **columna A/B/C** según comorbilidad cardio-renal y
    presentación; la columna B se subdivide por IAM/IC o banda de VFGe. Fármacos solo del
    documento: MET, iSGLT2, IDPP4=Vildagliptina, insulina basal, ATV, AAS, ARA II.
  - `CKDModule.swift`: estratifica por **mapa de calor KDIGO** VFGe(G1–G5)×RAC(A1–A3) → 5
    niveles de progresión (la celda G3a-A1 se divide por edad ≥65/<65). Tratamiento base
    Losartán 50 + Atorvastatina 40; seguimiento por color de progresión.
  - `PSCVCalculator.swift`: calculadora **nativa del PSCV chileno** (tablas de Framingham-Chile
    del Anexo 9, OT PSCV 2017). Estima el riesgo coronario a 10 años, aplica modificadores que
    suben categoría (ECV prematura familiar, síndrome metabólico) y devuelve categoría final
    (bajo/moderado/alto). El cribado de criterios de alto riesgo NO se duplica: vive en
    `RiskCalculator`.
  - `HEARTSCalculator.swift`: calculadora **HEARTS/OPS** (tablas WHO/ISH 2019 de la región Sur
    de las Américas, extraídas de la app oficial PAHO). Modos lab (con colesterol) y no-lab
    (con IMC). Distingue si el riesgo viene de la tabla o del cribado de condiciones previas.

- `Views/` — SwiftUI.
  - `HomeView`: portada con identidad de marca y un **switch central PSCV ↔ HEARTS** que
    decide el flujo del botón de acción. Botón de información (esquina superior izquierda) con
    efecto **Liquid Glass** (helper `liquidGlassCircle`, iOS 26+ con respaldo a material).
  - Flujo PSCV: `HomeView` → `InputFlowView` (**un único scroll vertical**: todas las secciones
    —datos del paciente, cribado/pesquisa prioritaria, estimación de RCV, función renal,
    tratamiento— apiladas, con el resultado de RCV reportado **automáticamente** al final vía
    `RiskResultSection`, sin paginar ni cambiar de pantalla) que embebe `ConductView` (una
    tarjeta por módulo, cada una con su `SourceFooter` citando la vía).
  - Flujo HEARTS: `HomeView` → `HEARTSCalculatorView` (calculadora de RCV a 10 años sobre
    `HEARTSCalculator`).
  - `AboutView`: cabecera de marca con versión leída del bundle, fuentes clínicas como tarjetas
    con ícono/color por vía (`SourceCard` + `ReliabilityBadge`), botón de reporte (mailto),
    disclaimers y pie "Hecha en Chile".
  - `Components.swift`: bloques de UI reutilizables (`ConductCard`, `InfoRow`, `BulletRow`,
    `StepRow`, `CollapsibleList`, `ExclusionBanner`, `ReferralBanner`, `SourceFooter`).
    `ConductView` solo arma las tarjetas con estos componentes. `InputFlowView` mantiene sus
    propios helpers privados (`SectionHeader`, `LabeledRow`, `InfoBanner`).

Toda la lógica clínica vive en Swift (`Engine/`); no hay JSON de datos clínicos — cada vía es
una única fuente de verdad en su módulo.

### Flujo de una evaluación

`Patient` (InputFlowView) → `RiskCalculator.calculate` corre **primero** (pesquisa) →
`ConductView` invoca cada módulo del Engine de forma independiente (HTA usa `riskResult.isHigh`
para meta/seguimiento; DM2 y ERC solo necesitan el `Patient`). Cada módulo devuelve `nil`
cuando no aplica (p. ej. DM2 si el paciente no es diabético) y la tarjeta no se muestra.

## Convenciones

- Español de Chile en toda la UI y comentarios clínicos.
- Entrada de la app: `CardioRutaApp.swift` (struct `@main` `CardioRutaApp`) → `HomeView`
  (SwiftUI puro, sin SwiftData). Al primer inicio se presenta `ProfessionalGateView`
  (confirmación de uso profesional, directriz App Store 1.4.1); la aceptación se guarda en
  `@AppStorage("professionalUseAccepted")`. Solo se persisten dos booleanos no identificables:
  ese y `@AppStorage("consensus2026Enabled")` (toggle del modo "Consenso 2026" en `AboutView`,
  leído por `InputFlowView` y `RiskResultSection`). Ningún dato de paciente se persiste.
- Disclaimer obligatorio visible: herramienta de apoyo, no reemplaza el juicio clínico.
- Memoria del proyecto (contexto persistente entre sesiones) en
  `~/.claude/projects/-Users-felipealvarez-Documents-CardioRuta/memory/`.
- Commits en español; co-autoría de Claude al final del mensaje.
