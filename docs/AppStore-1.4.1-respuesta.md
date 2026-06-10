# Rechazo App Store — Guideline 1.4.1 (Safety · Physical Harm)

## Estado actual (importante)

El primer rechazo tenía **dos puntos** bajo 1.4.1:

1. **Citas/enlaces a fuentes** → **RESUELTO**. Tras agregar `ClinicalSource`,
   los `SourceFooter` en cada tarjeta y la sección "Fuentes y referencias" de
   `AboutView`, el segundo rechazo **ya no menciona** las citas.
2. **Clearance regulatorio** → **PENDIENTE**. La respuesta por texto
   ("este tipo de software no requiere registro en Chile") **ya se envió una vez
   y fue rechazada de nuevo**, con la misma frase: *"please attach your
   regulatory approval documentation"*.

**Conclusión:** un tercer correo solo con argumentos volverá a fallar. Apple
quiere un **documento adjunto**. La vía elegida es un **atestado profesional
firmado** (ver `AppStore-1.4.1-atestado-medico.md`).

## Qué hacer ahora

1. Completar y firmar el atestado de `AppStore-1.4.1-atestado-medico.md`
   (papel membretado, N° de registro de la Superintendencia de Salud), exportar
   a **PDF**.
2. En el envío rechazado: **App Review Information** → adjuntar el PDF y pegar la
   **"Nota breve"** del mismo archivo (acompaña al adjunto, no lo reemplaza).
3. Reenviar para revisión. No requiere build nuevo; si igual se sube uno,
   mantener intactos el gate de uso profesional y los descargos.

## Por qué se dispara 1.4.1 aquí

Lo gatillan las **calculadoras de RCV** (Framingham/HEARTS = "health
calculations") y los **algoritmos de tratamiento** (fármaco + dosis = "treatment
advice"). Citar las fuentes resolvió el sub-punto de citas, pero no el de
clearance: por eso hace falta el documento.

## Si el atestado no basta (planes de respaldo)

- **Determinación del ISP**: solicitar al Instituto de Salud Pública un
  pronunciamiento escrito de que el software **no** es dispositivo médico
  regulado. Es la prueba más fuerte; toma tiempo.
- **Aval institucional**: carta del CESFAM / Servicio de Salud de Antofagasta,
  universidad o sociedad médica.
- **Palanca de código** (drástica): que la app muestre las tablas/algoritmos
  oficiales para que el profesional los aplique, sin emitir recomendación ni
  cálculo de riesgo individual, saliendo del alcance de 1.4.1. Cambia el
  propósito de la app.

## Respaldo ya presente en la app

- `ProfessionalGateView`: confirmación de uso profesional al primer inicio
  ("No emite diagnósticos ni prescripciones... la decisión recae en el
  profesional tratante").
- `AboutView` → "Descargo de responsabilidad".
- `ClinicalSource` + `SourceFooter`: cada vía/calculadora enlaza a su documento
  oficial de MINSAL/OPS (sub-punto de citas, ya resuelto).
- Disponibilidad en App Store **restringida a Chile**.
