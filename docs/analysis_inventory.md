# Inventario de scripts, datos y salidas

Este inventario describe los componentes incluidos en el repositorio y distingue
entre archivos publicados, datos protegidos y artefactos locales ignorados por Git.

## Resumen

| Componente | Cantidad documentada | Ubicación |
|---|---:|---|
| Scripts originales inventariados | 14 | [`original_scripts_manifest.csv`](../provenance/manifests/original_scripts_manifest.csv) |
| Scripts reproducibles principales | 10 scripts + 2 orquestadores | [`scripts/R/fase2/`](../scripts/R/fase2) y [`scripts/R/fase3/`](../scripts/R/fase3) |
| Script histórico adaptado | 1 | [`scripts/R/exploratory/EROS.R`](../scripts/R/exploratory/EROS.R) |
| Scripts de figuras | 1 | [`scripts/R/fase4_figuras/`](../scripts/R/fase4_figuras) |
| Datos protegidos | 2 archivos externos | [`dataset_fingerprints.csv`](../provenance/manifests/dataset_fingerprints.csv) |
| Artefactos preservados de línea base | 34 archivos agregados o de registro | [`outputs/baseline/`](../outputs/baseline) |
| Figuras principales preservadas | 4 PNG | [`outputs/baseline/fase4_figures/`](../outputs/baseline/fase4_figures) |

## Scripts originales identificados

El archivo
[`original_scripts_manifest.csv`](../provenance/manifests/original_scripts_manifest.csv)
identifica 14 scripts históricos, sus rutas relativas originales y sus huellas
SHA-256 iniciales.

| Tipo | ID | Archivo reproducible | Función |
|---|---|---|---|
| Exploratorio | `SCR-00` | [`EROS.R`](../scripts/R/exploratory/EROS.R) | Análisis histórico exploratorio EROS-10/EROS-8 |
| Fase 2 | `SCR-F2-00` | [`00_config_y_datos.R`](../scripts/R/fase2/00_config_y_datos.R) | Carga, puntuación y BADS reconstruida |
| Fase 2 | `SCR-F2-01` | [`01_codificacion_y_sensibilidad.R`](../scripts/R/fase2/01_codificacion_y_sensibilidad.R) | Sensibilidad de codificación |
| Fase 2 | `SCR-F2-02` | [`02_analisis_factorial.R`](../scripts/R/fase2/02_analisis_factorial.R) | AFE, AFC y ESEM |
| Fase 2 | `SCR-F2-03` | [`03_fiabilidad_y_test_retest.R`](../scripts/R/fase2/03_fiabilidad_y_test_retest.R) | Fiabilidad y test-retest |
| Fase 2 | `SCR-F2-04` | [`04_relaciones_eros_bads.R`](../scripts/R/fase2/04_relaciones_eros_bads.R) | Relaciones EROS-8/BADS |
| Fase 2 | `SCR-F2-05` | [`05_irt_e_invarianza.R`](../scripts/R/fase2/05_irt_e_invarianza.R) | GRM y análisis descriptivo por sexo |
| Fase 2 | `SCR-F2-RUN` | [`run_all.R`](../scripts/R/fase2/run_all.R) | Orquestador de Fase 2 |
| Fase 3 | `SCR-F3-00` | [`00_datos_f3.R`](../scripts/R/fase3/00_datos_f3.R) | Carga y puntuación definitiva |
| Fase 3 | `SCR-F3-01` | [`01_afc_y_ceros_f3.R`](../scripts/R/fase3/01_afc_y_ceros_f3.R) | AFC y sensibilidad a ceros |
| Fase 3 | `SCR-F3-02` | [`02_irt_f3.R`](../scripts/R/fase3/02_irt_f3.R) | M2 y 2D-GRM |
| Fase 3 | `SCR-F3-03` | [`03_fiab_retest_bads_f3.R`](../scripts/R/fase3/03_fiab_retest_bads_f3.R) | Fiabilidad, test-retest y BADS |
| Fase 3 | `SCR-F3-RUN` | [`run_fase3.R`](../scripts/R/fase3/run_fase3.R) | Orquestador de Fase 3 |
| Fase 4 | `SCR-F4-FIG` | [`generar_figuras_manuscrito.R`](../scripts/R/fase4_figuras/generar_figuras_manuscrito.R) | Figuras principales y suplementarias |

El script histórico
[`EROS.R`](../scripts/R/exploratory/EROS.R)
no debe utilizarse como entrypoint principal del análisis reproducible.

## Infraestructura compartida

[`common_paths.R`](../scripts/R/common_paths.R) resuelve rutas locales y directorios
de salida sin incluir rutas personales.

La instalación de paquetes se documenta en
[`environment/R/install_packages.R`](../environment/R/install_packages.R).

Las pruebas disponibles son:

- [`test_scoring_and_bounds.R`](../tests/unit/test_scoring_and_bounds.R);
- [`test_pipeline_synthetic.R`](../tests/integration/test_pipeline_synthetic.R);
- [`test_regression_against_baseline.R`](../tests/regression/test_regression_against_baseline.R);
- [`test_repo_integrity.py`](../tests/integrity/test_repo_integrity.py).

## Datos protegidos de entrada

[`dataset_fingerprints.csv`](../provenance/manifests/dataset_fingerprints.csv)
registra dos conjuntos externos:

| Identificador | Archivo lógico | Contenido | Estado de distribución |
|---|---|---|---|
| `DAT-MAESTRA` | `BADS_EROS.xlsx` | Datos transversales EROS-10 y BADS-25; `N = 289` | No distribuido |
| `DAT-REGISTRO` | `Registro Quincenal BADS EROS ATQ.xlsx` | Registro longitudinal; hoja EROS | No distribuido |

Las rutas reales deben configurarse mediante variables de entorno o
`config/paths.local.toml`. Los datos individuales no deben copiarse a
`outputs/reproduced/` ni al repositorio Git.

## Datos sintéticos

La prueba de integración crea su propio conjunto sintético dentro de `tempdir()` y
no requiere archivos versionados ni una carpeta persistente dentro de `data/`.

La documentación general de datos se encuentra en
[`data/README.md`](../data/README.md).

## Resultados preservados

La línea base agregada contiene tablas en:

- [`outputs/baseline/fase2_tables/`](../outputs/baseline/fase2_tables);
- [`outputs/baseline/fase3_tables/`](../outputs/baseline/fase3_tables);
- [`outputs/baseline/fase4_figures/`](../outputs/baseline/fase4_figures).

La matriz comparativa completa se encuentra en
[`outputs/comparisons/baseline_vs_reproduced.csv`](../outputs/comparisons/baseline_vs_reproduced.csv).

### Archivos no publicados

Los siguientes resultados pueden contener identificadores o cuasi-identificadores
de participantes y no deben distribuirse:

- `T_F3_01_detalle_8_casos_con_ceros.csv`;
- `base_analitica_eros_bads.csv`;
- `07_TABLAS_FINALES.xlsx`;
- `TABLAS_FINALES_EROS8.xlsx`.

El manifiesto [`results_manifest.csv`](../provenance/manifests/results_manifest.csv)
conserva huellas históricas de resultados retirados o protegidos. Su presencia en el
manifiesto no implica que todos los archivos listados estén disponibles actualmente
en el repositorio.

## Productos reproducidos locales

Las nuevas ejecuciones generan artefactos locales en:

- [`outputs/reproduced/fase2_tables/`](../outputs/reproduced/fase2_tables);
- [`outputs/reproduced/fase3_tables/`](../outputs/reproduced/fase3_tables);
- [`outputs/reproduced/fase4_figures/`](../outputs/reproduced/fase4_figures);
- [`provenance/execution_logs/`](../provenance/execution_logs).

Estos directorios pueden contener datos derivados o archivos sensibles. Las reglas
de exclusión se mantienen en [`.gitignore`](../.gitignore).

## Documentación relacionada

- [Trazabilidad de scripts](script_traceability.md)
- [Protocolo de reproducibilidad](reproducibility_protocol.md)
- [Informe de validación](validation_report.md)
- [Correspondencia con el manuscrito](manuscript_correspondence.md)
- [Decisiones técnicas y desviaciones](decisions_and_deviations.md)
