# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Qué es esto

App iOS nativa (Swift / SwiftUI) de apoyo a la decisión clínica para la Atención Primaria
de Salud (APS) chilena. Implementa **exclusivamente las tres vías clínicas oficiales de
MINSAL/HEARTS**: Hipertensión Arterial (HTA), Diabetes Mellitus tipo 2 (DM2) y Enfermedad
Renal Crónica (ERC). El autor es médico general (CESFAM María Elena, Región de Antofagasta).

## Regla clínica que gobierna todo el contenido

**Nada de valores "de memoria".** Cada fármaco, dosis, meta, corte y criterio debe provenir
literalmente de uno de los tres documentos oficiales chilenos, y el código lo marca con un
comentario `// FUENTE: <vía clínica>`. No se incorpora ninguna guía extranjera (OMS 2019,
Framingham, ESC/EAS, ADA, etc.) ni fármacos fuera de los que nombra cada vía. Si una vía
dice "meta individualizada", no inventar una cifra (p. ej. la meta de HbA1c en DM2 es
"individualizada", **no** `<7%`).

Los PDFs fuente viven fuera del repo, en las carpetas Downloads del autor
(`clinica-hipertension-chile.pdf`, `clinica-diabetes-mellitus-tipo-2-chile.pdf`,
`Vía-Clinica-ERC_version-FINAL_.pdf`). Si vas a modificar lógica clínica y no tienes el PDF
a la vista, pídelo antes de escribir valores.

## Build / test

No hay toolchain de iOS para build completo en este entorno; **el autor compila y depura en
Xcode**. Para verificar el trabajo aquí se usan dos niveles:

```bash
# Type-check de toda la lógica clínica (lo más fiable sin SDK de iOS):
cd "Via Clinica" && swiftc -typecheck -sdk "$(xcrun --show-sdk-path --sdk macosx)" Models/*.swift Engine/*.swift

# Parse de sintaxis de las vistas SwiftUI (usan APIs iOS-only → no type-check en macOS):
cd "Via Clinica" && for f in Views/*.swift; do swiftc -parse "$f"; done
```

Salida vacía = OK. Haz **ambos** antes de dar por terminado un cambio.

El proyecto Xcode usa **PBXFileSystemSynchronizedRootGroup**: Xcode toma automáticamente los
archivos `.swift` que crees o borres dentro de `Via Clinica/` — **no** edites
`project.pbxproj` al agregar o eliminar archivos.

Tests: target `Via ClinicaTests` (XCTest), se corren desde Xcode (⌘U). `RiskCalculatorTests`
cubre la pesquisa de riesgo alto; es determinista y no depende de datos externos.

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

- `Engine/` — un singleton por módulo, toda la lógica clínica vive aquí.
  - `RiskCalculator.swift`: **pesquisa prioritaria**. Detecta condiciones que por sí solas
    determinan Riesgo Alto (DM2, ECV establecida, IAM/IC, DM2 con daño de órgano blanco, ERC
    avanzada con VFGe<45 o RAC>300). Si hay alguna → devuelve `RiskResult.autoHigh` y se
    **omiten los demás indicadores**. Si no hay → `RiskResult.undetermined` (estratificar con
    HEARTS/OT PSCV) o `.manual` si el clínico ya ingresó el nivel.
  - `HypertensionProtocol.swift`: algoritmo escalonado fijo (Losartán+Amlodipino+HCT),
    3 grupos (solo HTA / HTA+DM o ERC / HTA+ECV) con sus metas, AAS y estatinas, umbral de
    inicio, exclusiones "NO APLICA", seguimiento por RCV, MEV y vacunación.
  - `DiabetesModule.swift`: selecciona **columna A/B/C** según comorbilidad cardio-renal y
    presentación; la columna B se subdivide por IAM/IC o banda de VFGe. Fármacos solo del
    documento: MET, iSGLT2, IDPP4=Vildagliptina, insulina basal, ATV, AAS, ARA II.
  - `CKDModule.swift`: estratifica por **mapa de calor KDIGO** VFGe(G1–G5)×RAC(A1–A3) → 5
    niveles de progresión (la celda G3a-A1 se divide por edad ≥65/<65). Tratamiento base
    Losartán 50 + Atorvastatina 40; seguimiento por color de progresión.

- `Views/` — SwiftUI.
  - Flujo: `HomeView` → `InputFlowView` (4 pasos; **el paso 1 es la pesquisa prioritaria** y
    permite saltar directo al resultado) → `RiskResultView` (semáforo + motivos del riesgo
    alto) que embebe `ConductView` (una tarjeta por módulo, cada una con su `SourceFooter`
    citando la vía). `AboutView` lista fuentes y disclaimers.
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
- Entrada de la app: `Via_ClinicaApp.swift` → `HomeView` (SwiftUI puro, sin SwiftData).
- Disclaimer obligatorio visible: herramienta de apoyo, no reemplaza el juicio clínico.
- Memoria del proyecto (contexto persistente entre sesiones) en
  `~/.claude/projects/-Users-felipealvarez-Downloads-Via-Clinica/memory/`.
- Commits en español; co-autoría de Claude al final del mensaje.
