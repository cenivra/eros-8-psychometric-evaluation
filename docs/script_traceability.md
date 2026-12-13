# Trazabilidad de scripts

Este documento identifica los componentes de código que integran el flujo
reproducible y explica su relación con las tablas, figuras y datos protegidos.

## Flujo principal

```text
Datos clínicos protegidos
  (BADS_EROS.xlsx + Registro Quincenal)
                    |
                    v
common_paths.R
  - resuelve rutas locales
  - configura directorios de salida
                    |
        +-----------+-----------+
        v                       v
Fase 2                     Fase 3
run_all.R                  run_fase3.R
        |                       |
        v                       v
Puntuación, AFE/AFC,        AFC, IRT, fiabilidad,
fiabilidad, BADS, IRT       test-retest y cierre
        |                       |
        +-----------+-----------+
                    v
generar_figuras_manuscrito.R
                    |
                    v
Tablas agregadas, figuras y logs locales
```

## Puntos de entrada soportados

| Componente | Entrypoint | Propósito |
|---|---|---|
| Configuración | [`common_paths.R`](../scripts/R/common_paths.R) | Resolver rutas locales y directorios sin rutas absolutas |
| Fase 2 | [`run_all.R`](../scripts/R/fase2/run_all.R) | Ejecutar preparación y análisis de la fase 2 |
| Fase 3 | [`run_fase3.R`](../scripts/R/fase3/run_fase3.R) | Ejecutar AFC, IRT, fiabilidad y cierre |
| Figuras | [`generar_figuras_manuscrito.R`](../scripts/R/fase4_figuras/generar_figuras_manuscrito.R) | Regenerar las figuras principales y suplementarias |

Los entrypoints deben ejecutarse desde la raíz del repositorio. Los scripts pueden
resolver la ruta del repositorio mediante `common_paths.R`, pero requieren que
la configuración local apunte a los datos protegidos.

## Configuración y rutas

[`common_paths.R`](../scripts/R/common_paths.R) define:

- `REPO_ROOT`: raíz del repositorio;
- `RUTA_MAESTRA`: ruta local al Excel principal;
- `RUTA_REGISTRO`: ruta local al registro quincenal;
- `DIR_RLIB`: biblioteca R opcional;
- `DIR_OUT_F2`, `DIR_OUT_F3` y `DIR_OUT_F4`: directorios reproducidos;
- `DIR_LOGS`: registros de ejecución.

No debe utilizarse una ruta absoluta personal dentro de scripts versionados.
Las rutas locales deben configurarse mediante variables de entorno o un archivo
`config/paths.local.toml` derivado de
[`paths.example.toml`](../config/paths.example.toml).

## Fase 2

### Preparación

[`00_config_y_datos.R`](../scripts/R/fase2/00_config_y_datos.R):

- carga las hojas `EROS` y `BADS`;
- verifica tamaños y coincidencia de IDs;
- define EROS-8, sus factores y los ítems BADS;
- reconstruye puntuaciones;
- crea escenarios de sensibilidad;
- escribe una base analítica derivada.

Salida local con datos individuales:

- `outputs/reproduced/fase2_tables/base_analitica_eros_bads.csv`.

Este archivo está excluido del control de versiones y no debe ser publicado.

### Secuencia ejecutada por `run_all.R`

| Orden | Script | Función principal | Salidas relevantes |
|---:|---|---|---|
| 1 | [`01_codificacion_y_sensibilidad.R`](../scripts/R/fase2/01_codificacion_y_sensibilidad.R) | Distribuciones y escenarios de codificación | `T01`, `T02`, figuras de sensibilidad |
| 2 | [`02_analisis_factorial.R`](../scripts/R/fase2/02_analisis_factorial.R) | Policóricas, AFE, AFC y ESEM | `T03`–`T10`, `F01` |
| 3 | [`03_fiabilidad_y_test_retest.R`](../scripts/R/fase2/03_fiabilidad_y_test_retest.R) | Alfa, omega, ICC e intervalos | `T11`–`T14`, `F02` |
| 4 | [`04_relaciones_eros_bads.R`](../scripts/R/fase2/04_relaciones_eros_bads.R) | Correlaciones EROS-8/BADS y comparaciones de completitud | `T15`–`T17`, `F03` |
| 5 | [`05_irt_e_invarianza.R`](../scripts/R/fase2/05_irt_e_invarianza.R) | GRM, M2 y resumen por sexo | `T18`–`T20`, `F04` |

Los scripts utilizan semillas fijadas en `2026` donde corresponde a cálculos
aleatorios o remuestreo.

### Artefactos finales de Fase 2

Además de los CSV, `run_all.R` genera:

- `outputs/reproduced/fase2_tables/TABLAS_FINALES_EROS8.xlsx`;
- `provenance/execution_logs/session_fase2.txt`.

El archivo Excel está excluido por `.gitignore` porque puede integrar datos derivados.

## Fase 3

[`run_fase3.R`](../scripts/R/fase3/run_fase3.R) carga primero
[`00_datos_f3.R`](../scripts/R/fase3/00_datos_f3.R), que construye los objetos
`df_f3`, las matrices EROS-8 y las variables BADS reconstruidas.

| Orden | Script | Función principal | Salidas principales |
|---:|---|---|---|
| 1 | [`01_afc_y_ceros_f3.R`](../scripts/R/fase3/01_afc_y_ceros_f3.R) | AFC, estimadores y sensibilidad a ceros | `T_F3_01`–`T_F3_06` |
| 2 | [`02_irt_f3.R`](../scripts/R/fase3/02_irt_f3.R) | M2, GRM y 2D-GRM | `T_F3_07`–`T_F3_09`, figuras IRT |
| 3 | [`03_fiab_retest_bads_f3.R`](../scripts/R/fase3/03_fiab_retest_bads_f3.R) | Fiabilidad, test-retest y correlaciones | `T_F3_10`–`T_F3_13`, resumen final |

La salida consolidada se escribe en
`outputs/reproduced/fase3_tables/08_RESULTADOS_FINALES.csv`.

Los artefactos sensibles incluyen:

- `T_F3_01_detalle_8_casos_con_ceros.csv`;
- `07_TABLAS_FINALES.xlsx`;
- tablas bajo `outputs/reproduced/fase3_tables/figuras`.

Estos nombres se excluyen o se mantienen fuera del control de versiones según las
reglas de `.gitignore`.

## Figuras

[`generar_figuras_manuscrito.R`](../scripts/R/fase4_figuras/generar_figuras_manuscrito.R)
lee resultados agregados de las fases 2 y 3 y genera:

- cuatro figuras principales;
- tres figuras suplementarias;
- versiones PNG, PDF y SVG para la mayoría de las figuras.

Las figuras se escriben en `outputs/reproduced/fase4_figures/` y el entorno de
ejecución se registra en
`provenance/execution_logs/sessionInfo_figuras_reproduced.txt`.

La línea base preservada contiene actualmente las cuatro figuras principales:

| Figura | Archivo |
|---|---|
| Modelo AFC | [`Figura1_Modelo_AFC_EROS8.png`](../outputs/baseline/fase4_figures/Figura1_Modelo_AFC_EROS8.png) |
| Asociaciones BADS | [`Figura2_Asociaciones_EROS8_BADS.png`](../outputs/baseline/fase4_figures/Figura2_Asociaciones_EROS8_BADS.png) |
| Test-retest | [`Figura3_TestRetest_EROS8.png`](../outputs/baseline/fase4_figures/Figura3_TestRetest_EROS8.png) |
| Distribución de reactivos | [`Figura4_Distribucion_Reactivos_EROS8.png`](../outputs/baseline/fase4_figures/Figura4_Distribucion_Reactivos_EROS8.png) |

## Script histórico exploratorio

[`scripts/R/exploratory/EROS.R`](../scripts/R/exploratory/EROS.R) es una copia
adaptada del análisis histórico. Se conserva para trazabilidad y comparación, pero:

- no es el entrypoint principal;
- puede instalar paquetes automáticamente;
- conserva operaciones exploratorias amplias;
- puede escribir archivos fuera de los directorios de reproducción;
- requiere revisión adicional antes de ejecutarlo como pipeline automatizado.

Las fases 2 y 3 son las rutas recomendadas para reproducir los resultados archivados.

## Correspondencia entre scripts y resultados

### Línea base

Los resultados preservados se encuentran en:

- [`outputs/baseline/fase2_tables/`](../outputs/baseline/fase2_tables);
- [`outputs/baseline/fase3_tables/`](../outputs/baseline/fase3_tables);
- [`outputs/baseline/fase4_figures/`](../outputs/baseline/fase4_figures).

Los archivos públicos no deben contener filas individuales ni cuasi-identificadores.

### Reproducción

Las ejecuciones nuevas deben escribirse únicamente en:

- [`outputs/reproduced/fase2_tables/`](../outputs/reproduced/fase2_tables);
- [`outputs/reproduced/fase3_tables/`](../outputs/reproduced/fase3_tables);
- [`outputs/reproduced/fase4_figures/`](../outputs/reproduced/fase4_figures).

Estos directorios están excluidos del control de versiones.

## Integridad y trazabilidad

La prueba [`test_repo_integrity.py`](../tests/integrity/test_repo_integrity.py):

- compara hasta 14 scripts originales externos contra sus huellas iniciales;
- detecta rutas personales o absolutas prohibidas;
- busca archivos privados conocidos y archivos Excel dentro del repositorio.

El manifiesto [`original_scripts_manifest.csv`](../provenance/manifests/original_scripts_manifest.csv)
registra las rutas relativas y las huellas SHA-256 iniciales. Las decisiones sobre
desviaciones se documentan en
[Decisiones técnicas y desviaciones](decisions_and_deviations.md).

## Documentación relacionada

- [Protocolo de reproducibilidad](reproducibility_protocol.md)
- [Inventario de análisis](analysis_inventory.md)
- [Correspondencia con el manuscrito](manuscript_correspondence.md)
- [Informe de validación](validation_report.md)
