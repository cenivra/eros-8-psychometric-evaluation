# Inventario Exhaustivo de Scripts, Datos y Salidas (EROS-8)

El manifiesto legible por máquina con los 14 scripts originales, sus rutas relativas de origen y sus huellas SHA-256 iniciales se encuentra en `provenance/manifests/original_scripts_manifest.csv`, las huellas de datos protegidos en `provenance/manifests/dataset_fingerprints.csv` y las salidas de línea base en `provenance/manifests/results_manifest.csv`.

## 1. Scripts originales identificados (14)

| ID | Nombre | Ubicación original relativa | Lenguaje | Función | Semillas | Estado en repo |
|---|---|---|---|---|---|---|
| `SCR-00` | `EROS.R` | `Validacion EROS/EROS.R` | R | Exploratorio inicial EROS-10/EROS-8 | — | Copia adaptada (`scripts/R/exploratory/EROS.R`) |
| `SCR-F2-00` | `00_config_y_datos.R` | `.../FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES/` | R | Carga Excel, puntuación EROS-8 y reconstrucción BADS | — | Copia adaptada |
| `SCR-F2-01` | `01_codificacion_y_sensibilidad.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | Sensibilidad a ceros y no re-inversión F2 | — | Copia adaptada |
| `SCR-F2-02` | `02_analisis_factorial.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | Policóricas, KMO, AFE (oblimin), AFC WLSMV, ESEM | `2026` | Copia adaptada |
| `SCR-F2-03` | `03_fiabilidad_y_test_retest.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | Alfa/omega bootstrap, ICC(2,1), EEM, MDC95, Bland-Altman | `2026` | Copia adaptada |
| `SCR-F2-04` | `04_relaciones_eros_bads.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | Correlaciones Pearson/Spearman + FDR + Cook | — | Copia adaptada |
| `SCR-F2-05` | `05_irt_e_invarianza.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | GRM por subescala e invarianza descriptiva por sexo | `2026` | Copia adaptada + fix seguridad |
| `SCR-F2-RUN` | `run_all.R` | `.../07_SCRIPTS_REPRODUCIBLES/` | R | Orquestador Fase 2 (`T01..T20`) | — | Copia adaptada |
| `SCR-F3-00` | `00_datos_f3.R` | `.../FASE_3_CIERRE_VALIDACION/scripts/` | R | Carga definitiva y puntuación EROS-8 / BADS | — | Copia adaptada |
| `SCR-F3-01` | `01_afc_y_ceros_f3.R` | `.../FASE_3_CIERRE_VALIDACION/scripts/` | R | AFC (WLSMV, ULSMV, MLR) y sensibilidad `N=289/288/285` | `2026` | Copia adaptada |
| `SCR-F3-02` | `02_irt_f3.R` | `.../FASE_3_CIERRE_VALIDACION/scripts/` | R | Diagnóstico IRT `M2` y 2D-GRM en `N=285` | `2026` | Copia adaptada |
| `SCR-F3-03` | `03_fiab_retest_bads_f3.R` | `.../FASE_3_CIERRE_VALIDACION/scripts/` | R | Fiabilidad, ventanas test-retest, BADS `N=284` | `2026` | Copia adaptada |
| `SCR-F3-RUN` | `run_fase3.R` | `.../FASE_3_CIERRE_VALIDACION/scripts/` | R | Orquestador Fase 3 (`T_F3_01..13`, `08_RESULTADOS_FINALES`) | — | Copia adaptada |
| `SCR-F4-FIG` | `generar_figuras_manuscrito.R` | `.../FASE_4_FIGURAS_MANUSCRITO/scripts/` | R | Figuras 1–4 principales y S1–S3 suplementarias | `2026` | Copia adaptada + `dir.create` |

## 2. Datos protegidos de entrada (2)

- `DAT-MAESTRA` (`BADS_EROS.xlsx`, 97,298 bytes): hojas `EROS` y `BADS` (`N = 289`).
- `DAT-REGISTRO` (`Registro Quincenal BADS EROS ATQ.xlsx`, hoja `EROS`): seguimiento longitudinal (`n = 54` → `46` completos en T1 y T3).
