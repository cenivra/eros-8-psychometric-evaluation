# Informe de Validación y Comparación: Línea Base vs. Reproducción

**Entorno original de línea base:** `R 4.6.2 (2026-10-29 ucrt)`, `lavaan 0.7-3`, `psych 2.6.9`, `mirt 1.48`, `boot 1.3-32` (`outputs/baseline/fase3_tables/consola_fase3.txt`).  
**Entorno de reproducción en esta máquina:** `R 4.6.1 (2026-06-24 ucrt)`, `lavaan 0.6-21`, `psych 2.6.5`, `mirt 1.48`, `boot 1.3-32` (`provenance/execution_logs/consola_fase3_reproduced.txt`).

## Resumen de comparación (`outputs/comparisons/baseline_vs_reproduced.csv`)

- **28 / 34** tablas CSV (27 tras excluir `T_F3_01` con datos individuales del baseline compartido) mostraron **igualdad exacta** celda por celda.
- **6 / 34** tablas mostraron **diferencias explicadas por versión de paquetes (`lavaan` y `psych`)**, sin impacto en los resultados reportados en el manuscrito:

| Tabla | Estado | Diferencia máxima | Causa verificada |
|---|---|---|---|
| `T06_cargas_AFE_2F_EROS8.csv` | Diferencia explicada | Rotación de columnas | Mismos valores exactos (`0.763`, `-0.017`, `0.568`); `psych 2.6.5` vs `2.6.9` permutó el orden de los factores rotados (`ML1` ↔ `ML2`). |
| `T07_ajuste_AFC_ESEM_EROS8.csv` | Diferencia explicada | `<= 1e-3` | Variación menor en errores estándar/índices de `lavaan 0.6-21` vs `0.7-3`. |
| `T09_correlacion_interfactorial_EROS8.csv` | Equivalente numérico | `1.58e-4` | Estimación puntual idéntica (`0.602194`); diferencia de `0.00016` en `se` (`0.0475` vs `0.0477`). |
| `T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv` | Diferencia explicada | `<= 1e-3` | Ajuste ULSMV/WLSMV equivalente (`RMSEA` e índices idénticos a 3 decimales salvo `0.138` vs `0.137` en ULSMV robusto). |
| `T_F3_04_parametros_completos_AFC_2F_N289.csv` | Equivalente numérico | `1.45e-3` | Cargas estandarizadas idénticas; variación en 4.º decimal de `se` (`lavaan 0.6-21` vs `0.7-3`). |
| `T_F3_05_parametros_completos_AFC_2F_N285.csv` | Equivalente numérico | `1.68e-3` | Cargas estandarizadas idénticas; variación en 4.º decimal de `se` (`lavaan 0.6-21` vs `0.7-3`). |

## Resultados de pruebas automatizadas

- `tests/unit/test_scoring_and_bounds.R`: **APROBADA**
- `tests/integration/test_pipeline_synthetic.R`: **APROBADA**
- `tests/regression/test_regression_against_baseline.R`: **APROBADA** (`27 exact match, 6 version-explained diffs <= 2e-3`)
- `tests/integrity/test_repo_integrity.py`: **APROBADA** (`14/14` originales intactos, 0 rutas personales, 0 datos privados)
