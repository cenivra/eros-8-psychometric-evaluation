# Decisiones técnicas, hallazgos y desviaciones

Este documento registra las decisiones relevantes adoptadas durante la adaptación del
análisis histórico a un repositorio reproducible. Su propósito es distinguir entre
decisiones técnicas verificadas, hallazgos de auditoría y cambios necesarios para
preservar la privacidad de los datos clínicos.

> [!NOTE]
> Las decisiones documentadas en este archivo no modifican los resultados originales
> ni reponen datos protegidos. Las cifras reportadas provienen de las ejecuciones
> archivadas y de las pruebas incluidas en este repositorio.

## Resumen ejecutivo

| Tema | Estado | Resultado |
|---|---|---|
| Dependencias de R | Documentado y comparado | Las diferencias numéricas menores se atribuyen a versiones de `lavaan` y `psych`. |
| Privacidad de datos | Resuelto | Se excluyó del control de versiones todo material con registros individuales. |
| Portabilidad de rutas | Resuelto | Los scripts reproducibles usan rutas configurables y no contienen rutas personales. |
| Decisiones de codificación | Documentado | Se registran los criterios de exclusión, sensibilidad y recodificación. |
| Verificación | Probada | La integridad del repositorio pasó `14/14` comprobaciones; las pruebas R están documentadas. |

## Diferencias de entorno de R

**Contexto.** La línea base se ejecutó con R 4.6.2, `lavaan 0.7-3` y `psych 2.6.9`.
La reproducción disponible en el entorno actual utiliza R 4.6.1, `lavaan 0.6-21` y
`psych 2.6.5`.

**Hallazgo.** Las diferencias observadas son pequeñas y no afectan las cargas
sustantivas ni las conclusiones reportadas:

- Las cargas estandarizadas coinciden; en una tabla del AFE se permutó el nombre de
  las columnas correspondientes a los factores rotados.
- Los errores estándar del AFC pueden diferir como máximo en `1.68 × 10⁻³`.
- Los índices de ajuste son equivalentes dentro de la precisión de tres decimales.

**Decisión.** Se conservaron intactos los resultados originales de la línea base y se
registró la reproducción por separado. Las equivalencias se comprobaron en
[baseline_vs_reproduced.csv](../outputs/comparisons/baseline_vs_reproduced.csv) y se
detallan en el [Informe de validación](validation_report.md).

## Protección de datos y privacidad

Para reducir el riesgo de reidentificación, se excluyeron del control de versiones:

- `T_F3_01_detalle_8_casos_con_ceros.csv`;
- `base_analitica_eros_bads.csv`;
- los archivos consolidados `.xlsx`, incluido `07_TABLAS_FINALES.xlsx`;
- las salidas locales de `outputs/reproduced/`;
- los datos originales y registros clínicos longitudinales.

Estos archivos pueden contener identificadores, sexo, edad o sustancia principal.
Los archivos originales, fuera de este repositorio, no fueron modificados; sus
huellas SHA-256 se mantienen en
[`dataset_fingerprints.csv`](../provenance/manifests/dataset_fingerprints.csv) y
[`results_manifest.csv`](../provenance/manifests/results_manifest.csv).

Las reglas de exclusión se encuentran en `.gitignore`, y
`tests/integrity/test_repo_integrity.py` verifica que el repositorio no conserve rutas
personales, datos privados ni archivos clínicos identificables.

## Portabilidad de rutas y estructura de archivos

La copia de trabajo de
`scripts/R/fase4_figuras/generar_figuras_manuscrito.R` requería crear el directorio
de salida antes de exportar la Figura 3 y ajustar la referencia relativa a
`T17_correlaciones_EROS8_BADS.csv`.

**Decisión.** Se incorporó `dir.create()` antes de la exportación y se actualizaron
las rutas mediante `scripts/R/common_paths.R`. El script histórico original no fue
modificado.

Los scripts reproducibles utilizan `config/paths.example.toml` o variables de entorno
para localizar datos protegidos. Las rutas personales y las rutas absolutas de la
copia histórica deben evitarse en el repositorio.

## Decisiones del análisis

### Exclusión de P6 y P7: EROS-10 a EROS-8

En la versión EROS-10 se excluyeron los ítems P6 y P7 por la evidencia de construcción
psicométrica disponible. El modelo bidimensional histórico alcanzó un RMSEA de
`0.118`, frente a `0.100` en la solución EROS-8.

La sensibilidad y la codificación final se documentan en:

- `scripts/R/fase2/01_codificacion_y_sensibilidad.R`;
- `scripts/R/fase2/02_analisis_factorial.R`;
- `outputs/baseline/fase2_tables/T02_sensibilidad_codificacion_EROS8.csv`.

### Muestras y valores cero

Las diferencias de tamaño muestral se explican por escenarios distintos de exclusión
por cero o dato faltante:

- `N = 289`: muestra completa.
- `N = 288`: excluye el ID `88`, cuyo patrón es todo cero en EROS-8.
- `N = 285`: excluye los cuatro casos con ceros en EROS-8.
- `N = 284`: excluye los cuatro casos con ceros y el caso ID `258`, sin datos completos en BADS.

Los casos documentados fueron los identificadores `21`, `77`, `88` y `229`; el caso
`258` presentó datos faltantes en `P20-P25` de BADS. Estas decisiones se verificaron
en `scripts/R/fase3/00_datos_f3.R` y
`scripts/R/fase3/01_afc_y_ceros_f3.R`.

### Recodificación de F2

F2 ya se encontraba invertida en la captura de Excel. Un nuevo proceso
`5 - X` cambia la dirección y produce resultados incoherentes con la codificación
original:

- el alfa interno desciende de `0.782` a `0.392`;
- la correlación entre factores cambia de positiva a `r_F1_F2 = -0.582`.

Por ello se conserva la recodificación histórica de F2 y se utiliza una doble
verificación automática para detectar una inversión adicional. La sensibilidad de
F2 se encuentra en `scripts/R/fase2/01_codificacion_y_sensibilidad.R`.

### Fiabilidad test-retest

Se confirmó una ventana de seguimiento entre `14` y `45` días y un rango de edad
entre `17` y `68` años en el registro longitudinal. En el análisis intermedio se
incluyeron `n = 43` casos.

La codificación y los cálculos se documentan en
`scripts/R/fase3/03_fiab_retest_bads_f3.R`.

## Evidencia de verificación

Los cambios y reproducciones se verifican mediante:

1. `tests/unit/test_scoring_and_bounds.R`;
2. `tests/integration/test_pipeline_synthetic.R`;
3. `tests/regression/test_regression_against_baseline.R`;
4. `tests/integrity/test_repo_integrity.py`.

Los resultados vigentes se resumen en el
[`Informe de validación`](validation_report.md) y en la
[Registro de auditoría técnica](ponytail_review.md).
