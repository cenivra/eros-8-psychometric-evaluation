# Correspondencia entre el manuscrito y las reproduciones

Este documento relaciona los resultados presentados en el manuscrito con los scripts
que los producen y las tablas o figuras archivadas en el repositorio.

La correspondencia se utiliza para verificar trazabilidad; no sustituye la revisión
editorial del manuscrito ni demuestra por sí sola validez clínica o psicométrica.

## Convenciones de estado

| Estado | Significado |
|---|---|
| **Verificado — exacto** | La tabla reproducida coincide exactamente con la línea base. |
| **Verificado — equivalente** | Los puntos estimados coinciden o difieren dentro de tolerancias explicadas por versiones de paquetes. |
| **No disponible en el repositorio** | El resultado corresponde al manuscrito, pero el archivo fuente no se distribuye. |

Las diferencias numéricas menores se comparan con la tolerancia documentada en el
[Informe de validación](validation_report.md).

## Matriz principal

### Participantes y muestra

| Información | Evidencia en el repositorio | Estado |
|---|---|---|
| Base transversal: `N = 289` | [`T20_resumen_descriptivo_sexo_EROS8.csv`](../outputs/baseline/fase2_tables/T20_resumen_descriptivo_sexo_EROS8.csv) | Verificado — exacto |
| Distribución por sexo: `274` hombres y `15` mujeres | [`T20_resumen_descriptivo_sexo_EROS8.csv`](../outputs/baseline/fase2_tables/T20_resumen_descriptivo_sexo_EROS8.csv) | Verificado — exacto |
| Seguimiento completo: `n = 46` | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |
| Ventana longitudinal y mediana de `28` días | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |

Scripts relacionados:

- [`00_datos_f3.R`](../scripts/R/fase3/00_datos_f3.R)
- [`03_fiab_retest_bads_f3.R`](../scripts/R/fase3/03_fiab_retest_bads_f3.R)

### Sensibilidad y codificación

| Resultado | Evidencia | Estado |
|---|---|---|
| `14` respuestas cero distribuidas en `8` casos | [`T02_sensibilidad_codificacion_EROS8.csv`](../outputs/baseline/fase2_tables/T02_sensibilidad_codificacion_EROS8.csv) | Verificado — exacto |
| Muestras `N = 289`, `288` y `285` según el escenario | [`T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv`](../outputs/baseline/fase3_tables/T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv) | Verificado — exacto |
| F2 mantenida en su dirección ya recodificada en la captura | [`T02_sensibilidad_codificacion_EROS8.csv`](../outputs/baseline/fase2_tables/T02_sensibilidad_codificacion_EROS8.csv) | Verificado — exacto |

La decisión metodológica se documenta en
[Decisiones técnicas y desviaciones](decisions_and_deviations.md).

Scripts relacionados:

- [`01_codificacion_y_sensibilidad.R`](../scripts/R/fase2/01_codificacion_y_sensibilidad.R)
- [`01_afc_y_ceros_f3.R`](../scripts/R/fase3/01_afc_y_ceros_f3.R)
- [`00_datos_f3.R`](../scripts/R/fase3/00_datos_f3.R)

### Análisis factorial exploratorio

| Resultado reportado | Evidencia | Estado |
|---|---|---|
| Media total `24.73`, DE `5.39` | [`T02_sensibilidad_codificacion_EROS8.csv`](../outputs/baseline/fase2_tables/T02_sensibilidad_codificacion_EROS8.csv) | Verificado — exacto |
| KMO `0.816`; Bartlett `chi² = 1034.19` | [`T04_adecuacion_y_autovalores_EROS8.csv`](../outputs/baseline/fase2_tables/T04_adecuacion_y_autovalores_EROS8.csv) | Verificado — exacto |
| Varianza explicada bifactorial `55.1 %` | [`T05_comparacion_AFE_EROS8.csv`](../outputs/baseline/fase2_tables/T05_comparacion_AFE_EROS8.csv) | Verificado — exacto |

Script:

- [`02_analisis_factorial.R`](../scripts/R/fase2/02_analisis_factorial.R)

### Análisis factorial confirmatorio

| Resultado reportado | Evidencia | Estado |
|---|---|---|
| Modelo unifactorial: CFI `0.874`, RMSEA `0.177`, SRMR `0.093` | [`T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv`](../outputs/baseline/fase3_tables/T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv) | Verificado — exacto |
| Modelo bifactorial: CFI `0.962`, RMSEA `0.100`, SRMR `0.055` | [`T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv`](../outputs/baseline/fase3_tables/T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv) | Verificado — exacto |
| Comparación frente a un factor: `Δchi² = 58.714`, `gl = 1` | [`T_F3_03_comparacion_1F_vs_2F_WLSMV.csv`](../outputs/baseline/fase3_tables/T_F3_03_comparacion_1F_vs_2F_WLSMV.csv) | Verificado — exacto |
| Correlación interfactorial aproximada `r = 0.602` | [`T09_correlacion_interfactorial_EROS8.csv`](../outputs/baseline/fase2_tables/T09_correlacion_interfactorial_EROS8.csv) | Verificado — equivalente |

Scripts:

- [`01_afc_y_ceros_f3.R`](../scripts/R/fase3/01_afc_y_ceros_f3.R)
- [`02_analisis_factorial.R`](../scripts/R/fase2/02_analisis_factorial.R)

La correlación interfactorial mostró una diferencia menor en el error estándar
entre versiones de `lavaan`; el punto estimado coincide.

### Consistencia interna

| Resultado reportado | Evidencia | Estado |
|---|---|---|
| Total: `alpha = 0.792` | [`T11_fiabilidad_consistencia_interna_EROS8.csv`](../outputs/baseline/fase2_tables/T11_fiabilidad_consistencia_interna_EROS8.csv) | Verificado — exacto |
| Omega total bifactorial: `0.888` | [`T11_fiabilidad_consistencia_interna_EROS8.csv`](../outputs/baseline/fase2_tables/T11_fiabilidad_consistencia_interna_EROS8.csv) | Verificado — exacto |
| Factor 1: `alpha = 0.811` | [`T11_fiabilidad_consistencia_interna_EROS8.csv`](../outputs/baseline/fase2_tables/T11_fiabilidad_consistencia_interna_EROS8.csv) | Verificado — exacto |
| Factor 2: `alpha = 0.644` | [`T11_fiabilidad_consistencia_interna_EROS8.csv`](../outputs/baseline/fase2_tables/T11_fiabilidad_consistencia_interna_EROS8.csv) | Verificado — exacto |

Scripts:

- [`03_fiab_retest_bads_f3.R`](../scripts/R/fase3/03_fiab_retest_bads_f3.R)
- [`03_fiabilidad_y_test_retest.R`](../scripts/R/fase2/03_fiabilidad_y_test_retest.R)

### Confiabilidad test-retest

| Resultado | Evidencia | Estado |
|---|---|---|
| ICC total en muestra completa: `0.402` | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |
| Cambio promedio: `+2.74` puntos | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |
| EEM `3.61`; MDC95 `10` | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |
| Ventana `21–35` días: ICC total `0.465` | [`T_F3_11_test_retest_sensibilidad_intervalo.csv`](../outputs/baseline/fase3_tables/T_F3_11_test_retest_sensibilidad_intervalo.csv) | Verificado — exacto |

Los intervalos y cifras de Bland-Altman deben interpretarse junto con el cambio
promedio observado y no como límites de validez individual.

### Relaciones con BADS

| Resultado | Evidencia | Estado |
|---|---|---|
| F1 × Activación: `r = 0.350`, `N = 288` | [`T17_correlaciones_EROS8_BADS.csv`](../outputs/baseline/fase2_tables/T17_correlaciones_EROS8_BADS.csv) | Verificado — exacto |
| F2 × Evitación: `r = 0.173`, `N = 288` | [`T17_correlaciones_EROS8_BADS.csv`](../outputs/baseline/fase2_tables/T17_correlaciones_EROS8_BADS.csv) | Verificado — exacto |
| F2 × Social: `r = 0.234`, `N = 288` | [`T17_correlaciones_EROS8_BADS.csv`](../outputs/baseline/fase2_tables/T17_correlaciones_EROS8_BADS.csv) | Verificado — exacto |
| Correlaciones con muestra estricta `N = 284` | [`T_F3_13_correlaciones_BADS_estricto_N284.csv`](../outputs/baseline/fase3_tables/T_F3_13_correlaciones_BADS_estricto_N284.csv) | Verificado — exacto |

Scripts:

- [`04_relaciones_eros_bads.R`](../scripts/R/fase2/04_relaciones_eros_bads.R)
- [`03_fiab_retest_bads_f3.R`](../scripts/R/fase3/03_fiab_retest_bads_f3.R)

### Modelo GRM y M2

| Resultado | Evidencia | Estado |
|---|---|---|
| Discriminaciones F1: `1.715–2.801` | [`T_F3_08_parametros_SE_IRT_1a4.csv`](../outputs/baseline/fase3_tables/T_F3_08_parametros_SE_IRT_1a4.csv) | Verificado — exacto |
| Discriminaciones F2: `1.610–1.772` | [`T_F3_08_parametros_SE_IRT_1a4.csv`](../outputs/baseline/fase3_tables/T_F3_08_parametros_SE_IRT_1a4.csv) | Verificado — exacto |
| M2 bidimensional: `20.70`, `gl = 3`, RMSEA `0.144` | [`T_F3_07_diagnostico_IRT_M2_y_modelos.csv`](../outputs/baseline/fase3_tables/T_F3_07_diagnostico_IRT_M2_y_modelos.csv) | Verificado — exacto |

Script:

- [`02_irt_f3.R`](../scripts/R/fase3/02_irt_f3.R)

## Figuras

Las figuras archivadas en la línea base están disponibles como PNG:

| Figura | Archivo |
|---|---|
| Figura 1 — Modelo AFC | [Figura1_Modelo_AFC_EROS8.png](../outputs/baseline/fase4_figures/Figura1_Modelo_AFC_EROS8.png) |
| Figura 2 — Asociaciones EROS-8/BADS | [Figura2_Asociaciones_EROS8_BADS.png](../outputs/baseline/fase4_figures/Figura2_Asociaciones_EROS8_BADS.png) |
| Figura 3 — Test-retest | [Figura3_TestRetest_EROS8.png](../outputs/baseline/fase4_figures/Figura3_TestRetest_EROS8.png) |
| Figura 4 — Distribución de reactivos | [Figura4_Distribucion_Reactivos_EROS8.png](../outputs/baseline/fase4_figures/Figura4_Distribucion_Reactivos_EROS8.png) |

Script responsable:

- [`generar_figuras_manuscrito.R`](../scripts/R/fase4_figuras/generar_figuras_manuscrito.R)

## Limitaciones de la matriz

- El manuscrito anonimizado no se distribuye como archivo de origen y, por ello,
  la fila editorial final no puede verificarse contra texto vivo dentro del repositorio.
- Los archivos con datos individuales no están incluidos por razones de privacidad.
- Las comparaciones con la reproducción reflejan resultados agregados y no recuperan
  registros clínicos.
- Las diferencias producidas por versiones de R o paquetes se resumen en el
  [Informe de validación](validation_report.md); no deben interpretarse como
  discrepancias conceptuales.
