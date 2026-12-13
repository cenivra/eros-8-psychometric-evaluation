# Informe de validación y comparación

Este documento resume la comparación entre los resultados preservados de la línea
base y una reproducción ejecutada en el entorno disponible del proyecto.

## Alcance

La validación se limita a reproducibilidad computacional y comparación de resultados
agregados:

- igualdad celda por celda de tablas de salida;
- equivalencia numérica dentro de tolerancias;
- identificación de variaciones atribuibles a versiones de paquetes;
- ejecución de pruebas unitarias, sintéticas, de regresión e integridad.

No constituye una revisión clínica independiente ni demuestra validez psicométrica
por sí misma.

## Entornos comparados

| Componente | Línea base | Reproducción |
|---|---|---|
| R | 4.6.2, 29 octubre de 2026 | 4.6.1, 24 junio de 2026 |
| `lavaan` | 0.7-3 | 0.6-21 |
| `psych` | 2.6.9 | 2.6.5 |
| `mirt` | 1.48 | 1.48 |
| `boot` | 1.3-32 | 1.3-32 |

Evidencia registrada:

- [`consola_fase3.txt`](../outputs/baseline/fase3_tables/consola_fase3.txt);
- [`consola_fase3_reproduced.txt`](../provenance/execution_logs/consola_fase3_reproduced.txt).

## Resultados comparados

La comparación publicada se encuentra en
[`baseline_vs_reproduced.csv`](../outputs/comparisons/baseline_vs_reproduced.csv).

De las 34 tablas CSV consideradas:

- 28 coincidieron exactamente según la matriz comparativa;
- 6 presentaron diferencias de contenido o formato;
- las diferencias observadas quedaron dentro de las causas documentadas o se
  explicaron por permutación de columnas.

> [!NOTE]
> La tabla `T_F3_01_detalle_8_casos_con_ceros.csv` contiene registros de casos y no
> se distribuye. Por ello, la comparación pública reproducible excluye esa tabla:
> quedan 27 coincidencias exactas con 6 diferencias permitidas.

| Tabla | Resultado | Diferencia observada | Explicación |
|---|---|---|---|
| `T06_cargas_AFE_2F_EROS8.csv` | Permutación explicada | `0.894` al comparar posiciones directas | `psych 2.6.5` intercambia `ML1/ML2`; los valores permanecen equivalentes |
| `T07_ajuste_AFC_ESEM_EROS8.csv` | Equivalente | Diferencias menores | Variación asociada a `lavaan` |
| `T09_correlacion_interfactorial_EROS8.csv` | Equivalente | `1.58 × 10⁻⁴` | Estimación puntual coincidente; difiere el error estándar |
| `T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv` | Equivalente | Menor o igual a `1 × 10⁻³` | Índices WLSMV/ULSMV cercanos |
| `T_F3_04_parametros_completos_AFC_2F_N289.csv` | Equivalente | `1.45 × 10⁻³` | Diferencia en errores estándar de `lavaan` |
| `T_F3_05_parametros_completos_AFC_2F_N285.csv` | Equivalente | `1.68 × 10⁻³` | Diferencia en errores estándar de `lavaan` |

En `T06`, los tres valores relevantes siguen siendo los mismos
(`0.763`, `-0.017` y `0.568`), aunque cambie la asignación de nombre de columna
entre factores rotados.

## Criterios de aceptación

Una coincidencia puede clasificarse como:

| Clasificación | Criterio |
|---|---|
| Exacta | Lectura por R produce tablas idénticas |
| Equivalente | Diferencias numéricas dentro de `2 × 10⁻³` |
| Permutada | El conjunto numérico coincide, pero cambia el nombre u orden de factor |
| No comparada | La tabla contiene datos individuales protegidos |

El script de regresión:

- exige dimensiones iguales;
- exige coincidencia exacta salvo en seis tablas permitidas;
- verifica diferencias numéricas menores o iguales a `2 × 10⁻³`;
- excluye explícitamente la comparación posicional de `T06` por permutación.

Consulta:

- [`test_regression_against_baseline.R`](../tests/regression/test_regression_against_baseline.R).

## Pruebas automatizadas

| Prueba | Tipo | Estado documentado |
|---|---|---|
| [`test_scoring_and_bounds.R`](../tests/unit/test_scoring_and_bounds.R) | Unidad determinista | Aprobada |
| [`test_pipeline_synthetic.R`](../tests/integration/test_pipeline_synthetic.R) | Integración con datos sintéticos | Aprobada |
| [`test_regression_against_baseline.R`](../tests/regression/test_regression_against_baseline.R) | Regresión entre resultados agregados | Aprobada |
| [`test_repo_integrity.py`](../tests/integrity/test_repo_integrity.py) | Integridad, rutas y privacidad | Aprobada |

La prueba de integridad verificó `14/14` originales externos disponibles, `0` rutas
personales y `0` datos privados conocidos en el repositorio.

## Interpretación

Los resultados agregados son reproducibles con pequeñas variaciones entre entornos.
Las diferencias principales no afectan los puntos estimados ni las cifras redondeadas
presentadas en el manuscrito.

Sin embargo:

- no se demuestra una reproducción independiente con un conjunto nuevo de datos;
- no se sustituyen los ajustes metodológicos o la revisión estadística;
- no se verifica simultáneamente la validez clínica del instrumento;
- pequeñas diferencias pueden ser relevantes si se comparan con umbrales estrechos;
- una coincidencia no garantiza ausencia de errores compartidos en el código original.

## Limitaciones

- El proyecto no contiene un bloqueo completo de todas las versiones de paquetes
  mediante `renv`, contenedor o entorno reproducible completo.
- Los datos clínicos originales no están disponibles en el repositorio.
- La prueba de regresión depende de directorios locales de reproducción.
- Las tablas con filas individuales se excluyeron por privacidad.
- El conteo exacto debe distinguir la comparación interna completa de la
  distribución pública segura.

## Comandos de verificación

Ejecute desde la raíz del repositorio:

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
Rscript tests/regression/test_regression_against_baseline.R
python tests/integrity/test_repo_integrity.py
```

El conteo o resultado de una prueba debe interpretarse junto con el entorno de R
utilizado. Consulte el
[Protocolo de reproducibilidad](reproducibility_protocol.md) para la ejecución completa.
