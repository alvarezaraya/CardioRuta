# Vía Clínica PSCV

App iOS nativa (Swift / SwiftUI) de apoyo a la decisión clínica para la Atención Primaria de
Salud (APS) chilena. Implementa **exclusivamente las tres vías clínicas oficiales de
MINSAL / HEARTS**:

- **Hipertensión Arterial (HTA)**
- **Diabetes Mellitus tipo 2 (DM2)**
- **Enfermedad Renal Crónica (ERC)**

Funciona offline y no persiste datos identificables del paciente.

> ⚠️ Herramienta de **apoyo** a la decisión clínica. No reemplaza el juicio del profesional
> de salud ni la consulta presencial.

## Cómo funciona

1. **Pesquisa prioritaria de RCV.** El primer paso busca condiciones que por sí solas
   determinan **Riesgo Alto** (DM2, ECV establecida, IAM/IC, DM2 con daño de órgano blanco,
   ERC avanzada). Si hay alguna, se omiten los demás indicadores y se entrega el riesgo final.
2. **Conducta por módulo.** Según los datos ingresados se muestran las recomendaciones de cada
   vía: algoritmo escalonado de HTA, columnas A/B/C de DM2 y estratificación KDIGO de ERC.

## Principio del proyecto

Todo fármaco, dosis, meta y criterio proviene **literalmente** de uno de los tres documentos
oficiales chilenos (marcado en el código con `// FUENTE: <vía clínica>`). No se incorpora
ninguna guía extranjera ni valores "de memoria".

## Arquitectura

Separación estricta **datos → motor → vista**:

- `Models/` — structs de entrada/salida sin lógica (`Patient`, `RiskCategory`, `RiskResult`,
  `Conduct`).
- `Engine/` — un singleton por módulo con toda la lógica clínica (`RiskCalculator`,
  `HypertensionProtocol`, `DiabetesModule`, `CKDModule`). Cada vía es única fuente de verdad.
- `Views/` — SwiftUI: `HomeView` → `InputFlowView` → `RiskResultView` + `ConductView`, con
  componentes reutilizables en `Components.swift`.

## Desarrollo

Compilación y depuración finales en **Xcode**. Verificación rápida sin SDK de iOS:

```bash
# Type-check de la lógica clínica
cd "Via Clinica" && swiftc -typecheck -sdk "$(xcrun --show-sdk-path --sdk macosx)" Models/*.swift Engine/*.swift

# Parse de las vistas SwiftUI
cd "Via Clinica" && for f in Views/*.swift; do swiftc -parse "$f"; done
```

Tests en el target `Via ClinicaTests` (XCTest, ⌘U en Xcode).

El proyecto usa grupos sincronizados con el sistema de archivos: Xcode toma automáticamente
los `.swift` que se agreguen o eliminen dentro de `Via Clinica/`.
