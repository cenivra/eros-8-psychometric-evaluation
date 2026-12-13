# Registro de auditoría técnica

Este documento conserva el historial de hallazgos técnicos identificados durante la
adaptación del análisis a un repositorio reproducible. El nombre «Ponytail» se
conserva únicamente como referencia al proceso de auditoría realizado.

> [!NOTE]
> Esta página registra medidas correctivas y su verificación; no afirma que el
> análisis clínico o psicométrico haya recibido una certificación externa.

## Alcance

La auditoría revisó:

- privacidad y exclusión de datos individuales;
- portabilidad de rutas y dependencias;
- integridad de scripts originales;
- manejo de casos con ceros y datos faltantes;
- separación entre resultados de línea base y reproducción;
- pruebas unitarias, de integración, de regresión y de integridad.

## Resumen de resolución

| Área | Hallazgo | Estado | Evidencia |
|---|---|---|---|
| Privacidad | Había archivos con identificadores o cuasi-identificadores | Resuelto | `.gitignore`, prueba de integridad y manifiesto de resultados |
| Portabilidad | Había rutas personales en scripts reproducibles | Resuelto | [`common_paths.R`](../scripts/R/common_paths.R) y búsqueda automatizada |
| IRT | Existían fallos de rutas, comentarios y manejo de datos faltantes | Resuelto | [`05_irt_e_invarianza.R`](../scripts/R/fase2/05_irt_e_invarianza.R) |
| Separación de resultados | Existía riesgo de mezclar línea base y reproducción | Resuelto | Directorios separados y prueba de regresión |
| Pruebas | Faltaban comprobaciones sistemáticas | Resuelto | Pruebas unitarias, sintéticas, de regresión e integridad |

## Hallazgos y acciones

### 1. Datos individuales en archivos compartibles

Los archivos identificados podían contener identificadores, sexo, edad o información
clínica. Por ello se excluyeron del repositorio y del rastreo de Git:

- `T_F3_01_detalle_8_casos_con_ceros.csv`;
- `base_analitica_eros_bads.csv`;
- archivos `.xlsx`;
- resultados de `outputs/reproduced/`.

Acciones aplicadas:

- reglas de exclusión en [`.gitignore`](../.gitignore);
- verificación de archivos privados en
  [`test_repo_integrity.py`](../tests/integrity/test_repo_integrity.py);
- preservación de datos originales fuera del repositorio;
- registro de huellas SHA-256 en
  [`dataset_fingerprints.csv`](../provenance/manifests/dataset_fingerprints.csv).

### 2. Rutas personales y configuración

La copia adaptada del script exploratorio contenía rutas locales y referencias al
nombre del centro clínico.

Acciones aplicadas:

- centralización de rutas en [`common_paths.R`](../scripts/R/common_paths.R);
- configuración mediante `config/paths.example.toml` y variables de entorno;
- exclusión de `config/paths.local.toml` en `.gitignore`;
- búsqueda automática de rutas personales y absolutas.

### 3. Implementación IRT

En `05_irt_e_invarianza.R` se corrigieron:

- la llamada a `.libPaths()` para que dependa de una ruta opcional;
- el comentario referido a la muestra;
- el manejo de datos faltantes en la comparación por sexo.

La implementación mantiene explícitamente que el resultado por sexo es descriptivo
y no constituye invariancia psicométrica formal.

### 4. Mezcla de línea base y reproducción

Se separaron las rutas de salida:

- [`outputs/baseline/`](../outputs/baseline) contiene resultados preservados;
- [`outputs/reproduced/`](../outputs/reproduced) contiene reproducciones locales;
- [`outputs/comparisons/`](../outputs/comparisons) contiene la comparación agregada.

La prueba de regresión exige que cada tabla reproducida exista y que las diferencias
numéricas permitidas estén dentro de una tolerancia definida.

### 5. Cobertura automatizada

Se incorporaron o reforzaron:

- [`test_scoring_and_bounds.R`](../tests/unit/test_scoring_and_bounds.R);
- [`test_pipeline_synthetic.R`](../tests/integration/test_pipeline_synthetic.R);
- [`test_regression_against_baseline.R`](../tests/regression/test_regression_against_baseline.R);
- [`test_repo_integrity.py`](../tests/integrity/test_repo_integrity.py).

## Verificación actual

Comandos principales:

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
Rscript tests/regression/test_regression_against_baseline.R
python tests/integrity/test_repo_integrity.py
```

El estado registrado hasta el cierre de la auditoría fue:

- unidad determinista: aprobada;
- integración sintética: aprobada;
- integridad: `14/14` originales externos verificables intactos;
- datos privados: `0` detectados;
- rutas personales: `0` detectadas.

La prueba de integridad omite la verificación externa de originales si estos no
están presentes fuera del repositorio. En ese caso informa cuántos originales pudo
comparar y no reemplaza la conservación de las copias originales.

## Limitaciones

- Una auditoría técnica no sustituye una revisión metodológica independiente.
- La eliminación de archivos locales no garantiza que nunca puedan existir copias
  fuera de Git.
- Los resultados reproducibles deben interpretarse junto con el entorno de R y las
  diferencias documentadas por paquete.
- Los datos clínicos y las reglas éticas de acceso requieren controles propios
  fuera del control de versiones.

## Documentos relacionados

- [Correspondencia con el manuscrito](manuscript_correspondence.md)
- [Decisiones técnicas y desviaciones](decisions_and_deviations.md)
- [Informe de validación](validation_report.md)
- [Inventario de análisis](analysis_inventory.md)
