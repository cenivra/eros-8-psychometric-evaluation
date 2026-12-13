# Transparencia sobre el uso asistido por IA

Este documento resume el alcance de la asistencia de inteligencia artificial
utilizada durante la preparación del repositorio y la documentación de cierre del
proyecto EROS-8.

Su propósito es apoyar la trazabilidad y la declaración metodológica. No reemplaza
la autoría humana, la revisión científica ni la responsabilidad institucional sobre
el manuscrito, los datos o los resultados.

## Alcance de la asistencia

Las herramientas de IA participaron principalmente en tareas de apoyo:

- organización y redacción técnica;
- revisión de estructura y consistencia de documentos;
- adaptación de scripts y rutas locales;
- preparación de pruebas y manifiestos;
- comparación de archivos, tablas y resultados agregados;
- revisión de privacidad y detección de rutas personales;
- propuesta de cambios editoriales y documentación reproducible.

Las decisiones científicas, la aprobación de cambios y la interpretación de
resultados corresponden a la autoría del estudio.

> [!IMPORTANT]
> Ninguna herramienta de IA tuvo acceso autorizado a los datos clínicos originales
> dentro de este repositorio. Las comprobaciones se realizaron sobre scripts,
> metadatos, tablas agregadas y registros sin datos individuales.

## Flujo de trabajo documentado

### 1. Revisión editorial del manuscrito

La asistencia revisó aspectos editoriales del manuscrito, como estructura, claridad,
consistencia terminológica, organización IMRaD, correspondencia de tablas y figuras,
referencias y redacción técnica.

Los cambios aplicados al manuscrito debieron ser validados por los autores antes de
su envío o publicación.

### 2. Auditoría de reproducibilidad

La asistencia apoyó la organización de una copia reproducible de los análisis:

- inventario de scripts originales;
- adaptación de rutas absolutas;
- separación de datos protegidos y resultados públicos;
- generación de resultados agregados;
- comparación con la línea base;
- formalización de propiedades deterministas en Lean;
- preparación de pruebas unitarias, sintéticas, de regresión e integridad.

La implementación se relaciona con:

- [Trazabilidad de scripts](script_traceability.md);
- [Protocolo de reproducibilidad](reproducibility_protocol.md);
- [Informe de validación](validation_report.md);
- [Registro de auditoría técnica](ponytail_review.md).

### 3. Formalización matemática

Lean 4 y Mathlib se utilizaron para comprobar propiedades deterministas de las
puntuaciones EROS-8 y BADS-25.

Esta formalización verifica especificaciones matemáticas, no por sí sola:

- validez psicométrica;
- validez clínica;
- correspondencia exacta con datos reales;
- calidad de la inferencia estadística.

El alcance está descrito en el
[Informe de verificación formal](formal_verification_report.md).

### 4. Preparación del expediente

La asistencia también pudo apoyar la organización editorial y administrativa del
proyecto, incluyendo formatos de presentación, declaraciones, listas de verificación
y documentación para revisión.

Los documentos legales, éticos, institucionales o administrativos deben conservar
su información oficial y aprobarse por las personas autorizadas. No se deben
inferir aprobaciones de comité, firmas o autorizaciones por la existencia de un
documento generado o corregido con asistencia de IA.

## Herramientas y responsabilidades

La documentación debe declarar las herramientas efectivamente utilizadas y sus
versiones únicamente cuando estén verificadas en el entorno del proyecto.

La IA puede:

- redactar propuestas;
- identificar inconsistencias;
- ejecutar comprobaciones;
- sugerir correcciones;
- resumir información disponible.

La IA no puede por sí sola:

- aprobar una interpretación científica;
- verificar un consentimiento ético;
- certificar la validez de un instrumento;
- sustituir una revisión por pares;
- asumir autoría responsable.

Cada resultado asistido debe revisarse contra el código fuente, los datos protegidos
o la evidencia original antes de incorporarse al manuscrito.

## Conservación y trazabilidad

Los cambios relevantes se documentan en:

- [`decisions_and_deviations.md`](decisions_and_deviations.md);
- [`manuscript_correspondence.md`](manuscript_correspondence.md);
- [`script_traceability.md`](script_traceability.md);
- [`validation_report.md`](validation_report.md);
- [`ponytail_review.md`](ponytail_review.md).

Los resultados clínicos individuales no deben incorporarse a este resumen ni a
archivos de documentación. Las rutas locales y configuraciones privadas deben
excluirse mediante `.gitignore` y las comprobaciones de integridad.

## Declaración sugerida para el manuscrito

> Se utilizó asistencia de inteligencia artificial para apoyar tareas editoriales,
> organización documental y comprobación técnica del material reproducible.
> Los autores revisaron, aprobaron y son responsables de la versión final del
> manuscrito, las decisiones metodológicas y los resultados reportados.

La redacción final debe ajustarse a las políticas de la revista, a la
declaración institucional y a los instrumentos utilizados en el estudio.
