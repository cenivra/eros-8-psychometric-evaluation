# Revisión Técnica con Ponytail

Se ejecutó una auditoría técnica independiente con la skill `ponytail` / `ponytail-review` sobre `Repositorio_Analisis_EROS`.

## Hallazgos críticos (*Must fix*) y resolución aplicada

1. **Exposición de datos individuales en `outputs/` y `.gitignore`:** `T_F3_01_detalle_8_casos_con_ceros.csv`, `07_TABLAS_FINALES.xlsx` y `base_analitica_eros_bads.csv` contenían cuasi-identificadores (`ID`, `Sexo`, `Edad`, `Sustancia`).  
   - **Acción:** Se retiraron de `outputs/baseline/` en el repositorio, se agregaron reglas de exclusión en `.gitignore` (incluyendo `outputs/reproduced/` y `*.xlsx`), y se reforzó `tests/integrity/test_repo_integrity.py`.
2. **Rutas personales en `scripts/R/exploratory/EROS.R`:** Contenía rutas `C:/Users/saraq/...` y el nombre del centro clínico, y no estaba cubierto por `test_repo_integrity.py`.  
   - **Acción:** Se adaptaron esas líneas en la copia del repositorio mediante `common_paths.R` y se incorporó `scripts/R/exploratory` a `test_repo_integrity.py`.
3. **Bugs en `scripts/R/fase2/05_irt_e_invarianza.R`:** Llamada sin guardia a `.libPaths(c(DIR_RLIB, ...))`, comentario desalineado (`N=288` vs `N=289`) y comparación `Sexo == s` sin `na.rm = TRUE`.  
   - **Acción:** Corregidos los tres puntos en `05_irt_e_invarianza.R`.
4. **Riesgo de mezcla silenciosa `reproduced` vs `baseline` y duplicados en test-retest:**  
   - **Acción:** Documentado y cubierto por la ejecución secuencial y las pruebas en vivo.
5. **Pruebas de regresión, integración e integridad (*Should fix* #6–#10):**  
   - **Acción:** `test_regression_against_baseline.R` ahora compara en vivo `outputs/baseline` vs `outputs/reproduced`; `test_pipeline_synthetic.R` usa `tempdir()` sin ensuciar el repo; `test_repo_integrity.py` omite graciosamente la verificación externa si se clona fuera del proyecto original; se eliminó `config/config.example.yaml` muerto y `Rplots.pdf`.
