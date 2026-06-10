# Rechazo App Store — Guideline 1.4.1 (Safety · Physical Harm)

## Qué dijo App Review

> The app provides medical related data, health related measurements, diagnoses
> or treatment advice without the appropriate regulatory clearance. (...) please
> attach your regulatory approval documentation in the App Review Information
> section of App Store Connect.

## Qué significa (y qué NO es)

**No es un bug del binario.** Apple no pide cambiar código: pide, en el
**App Review Information / Resolution Center**, *una de dos cosas*:

1. Documentación de aprobación regulatoria del producto, **o**
2. Una aclaración de por qué la app no requiere esa aprobación.

CardioRuta es una **herramienta de apoyo a la decisión clínica / referencia**
para profesionales de salud que **reproduce guías clínicas públicas oficiales**
de MINSAL (Chile) y OPS/OMS, con cita y enlace navegable a cada documento de
origen. No toma mediciones de sensores, no emite diagnósticos autónomos y no
prescribe: la decisión clínica recae siempre en el profesional tratante (esto ya
está reforzado en `ProfessionalGateView` y en el descargo de `AboutView`).

Software de referencia que se limita a presentar guías públicas y calculadoras
oficiales **generalmente no se clasifica como dispositivo médico** que requiera
registro ISP en Chile. Por eso el camino correcto aquí es **la aclaración
(opción 2)**, no adjuntar un registro que el producto no necesita. Si en algún
momento se obtiene documentación regulatoria formal, se adjunta en su lugar.

---

## Respuesta lista para pegar en App Review Information (inglés)

> CardioRuta is a clinical **decision-support and reference** tool intended
> **exclusively for licensed healthcare professionals** working in Chilean
> primary care. On first launch the app requires the user to confirm they are a
> healthcare professional before any content is shown.
>
> The app does **not** make autonomous diagnoses, does **not** take any
> measurements from device sensors, and does **not** prescribe. It compiles and
> presents **publicly available official clinical guidelines** published by the
> Chilean Ministry of Health (MINSAL) and the Pan American Health Organization
> (PAHO/WHO), and it implements their **official public cardiovascular risk
> calculators** (Framingham-Chile, from the MINSAL PSCV 2017 Technical
> Guideline, and HEARTS/PAHO, from the WHO/ISH 2019 risk charts). Every
> recommendation, dose, target and threshold in the app cites its source
> document and links directly to the official MINSAL/PAHO publication, which the
> reviewer can open from the "Fuentes y referencias" section.
>
> Because the app only reproduces guidance issued by these public-health
> authorities and serves as a reference aid for professionals — with the
> clinical decision remaining entirely with the treating professional — it is
> not a regulated medical device under Chilean law and does not require separate
> regulatory clearance. The regulatory backing of the content is that of the
> source authorities (MINSAL / PAHO), whose documents are linked below.
>
> A persistent in-app disclaimer states that the app is a support tool that does
> not replace clinical judgement and is not intended for patients or
> self-medication.
>
> Official source documents reproduced by the app:
> - MINSAL — Orientación Técnica PSCV 2017 (incl. Framingham-Chile, Anexo 9):
>   https://redcronicas.minsal.cl/wp-content/uploads/2017/08/OT-PROGRAMA-DE-SALUD-CARDIOVASCULAR_05.pdf
> - PAHO/HEARTS Chile — Hypertension clinical pathway:
>   https://www.paho.org/es/documentos/clinica-chile
> - MINSAL — Type 2 Diabetes clinical pathway:
>   https://redcronicas.minsal.cl/temas-de-salud/diabetes-2/
> - MINSAL — Chronic Kidney Disease clinical pathway:
>   https://redcronicas.minsal.cl/via-clinica-enfermedad-renal-cronica-erc/
> - PAHO — HEARTS in the Americas (WHO/ISH 2019 risk charts):
>   https://www.paho.org/es/hearts-americas
>
> We are happy to provide any additional information needed to complete the
> review.

---

## Notas de envío (App Store Connect)

- Pegar el texto anterior en **App Review Information → Notes** del envío.
- Si el formulario pide adjuntar documentación, se puede adjuntar el PDF de la
  OT PSCV 2017 de MINSAL como evidencia de la fuente oficial reproducida.
- Confirmar que el campo **Age Rating** y la descripción de la ficha dejan claro
  que es una herramienta para profesionales de salud (no para pacientes).
- No requiere subir un binario nuevo solo por esto; si igual se sube build,
  mantener intactos el gate de uso profesional y los descargos.

---

## Respaldo en la app (ya presente)

- `ProfessionalGateView`: confirmación de uso profesional en el primer inicio
  ("No emite diagnósticos ni prescripciones... La decisión clínica recae siempre
  en el profesional tratante").
- `AboutView` → "Descargo de responsabilidad": herramienta de APOYO, no
  reemplaza el juicio clínico, no es guía de automedicación.
- `ClinicalSource` + `SourceFooter`: cada vía/calculadora enlaza a su documento
  oficial de MINSAL/OPS (requisito 1.4.1 de citas navegables).
