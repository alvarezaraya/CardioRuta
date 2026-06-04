# CardioRuta

App iOS nativa (Swift / SwiftUI) de apoyo a la decisión clínica para la Atención Primaria de
Salud (APS) chilena. Implementa **exclusivamente las tres vías clínicas oficiales de
MINSAL / HEARTS** y las dos calculadoras de riesgo cardiovascular oficiales del país:

- **Hipertensión Arterial (HTA)**
- **Diabetes Mellitus tipo 2 (DM2)**
- **Enfermedad Renal Crónica (ERC)**
- **Riesgo cardiovascular:** calculadora PSCV (Framingham-Chile, Anexo 9 OT PSCV 2017) y
  calculadora HEARTS/OPS (tablas WHO/ISH 2019, región Sur de las Américas).

Funciona offline y no persiste datos identificables del paciente.

> ⚠️ Herramienta de **apoyo** a la decisión clínica. No reemplaza el juicio del profesional
> de salud ni la consulta presencial.

## Cómo funciona

Desde la portada se elige el modo con un switch central:

- **PSCV (vías clínicas).**
  1. **Pesquisa prioritaria de RCV.** El primer paso busca condiciones que por sí solas
     determinan **Riesgo Alto** (DM2, ECV establecida, IAM/IC, DM2 con daño de órgano blanco,
     ERC avanzada). Si hay alguna, se omiten los demás indicadores y se entrega el riesgo final.
  2. **Conducta por módulo.** Según los datos ingresados se muestran las recomendaciones de
     cada vía: algoritmo escalonado de HTA, columnas A/B/C de DM2 y estratificación KDIGO de ERC.
- **HEARTS.** Calculadora directa del riesgo cardiovascular a 10 años según las tablas de la
  OPS para Chile.

## Principio del proyecto

Todo fármaco, dosis, meta y criterio proviene **literalmente** de un documento oficial chileno
(marcado en el código con `// FUENTE: <documento>`). Las únicas fuentes admitidas son las tres
vías clínicas, las tablas de Framingham-Chile del Anexo 9 de la OT PSCV 2017 y la calculadora
HEARTS/OPS. No se incorporan guías extranjeras ad hoc ni valores "de memoria".

## Arquitectura

Separación estricta **datos → motor → vista**:

- `Models/` — structs de entrada/salida sin lógica (`Patient`, `RiskCategory`, `RiskResult`,
  `Conduct`).
- `Engine/` — un singleton por módulo con toda la lógica clínica (`RiskCalculator`,
  `HypertensionProtocol`, `DiabetesModule`, `CKDModule`, `PSCVCalculator`, `HEARTSCalculator`).
  Cada vía es única fuente de verdad.
- `Views/` — SwiftUI: `HomeView` (switch PSCV ↔ HEARTS) → `InputFlowView` → `RiskResultView` +
  `ConductView` para el flujo PSCV, y `HEARTSCalculatorView` para el flujo HEARTS. Componentes
  reutilizables en `Components.swift`; `AboutView` con fuentes, versión y disclaimers.

## Desarrollo

Compilación y depuración finales en **Xcode**. Verificación rápida sin SDK de iOS:

```bash
# Type-check de la lógica clínica
cd CardioRuta && swiftc -typecheck -sdk "$(xcrun --show-sdk-path --sdk macosx)" Models/*.swift Engine/*.swift

# Parse de las vistas SwiftUI
cd CardioRuta && for f in Views/*.swift; do swiftc -parse "$f"; done
```

Tests en el target `CardioRutaTests` (XCTest, ⌘U en Xcode): `RiskCalculatorTests` cubre la
pesquisa de riesgo alto y `PSCVCalculatorTests` la calculadora Framingham-Chile.

El proyecto usa grupos sincronizados con el sistema de archivos: Xcode toma automáticamente
los `.swift` que se agreguen o eliminen dentro de `CardioRuta/`.

Hecha en Chile 🇨🇱
