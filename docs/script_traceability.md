# Trazabilidad de Scripts y Flujo de Análisis

## Flujo real reconstruido

```text
Datos originales protegidos (BADS_EROS.xlsx + Registro Quincenal)
      ↓  [scripts/R/fase2/00_config_y_datos.R | scripts/R/fase3/00_datos_f3.R]
Preparación, depuración de ceros (N=289 / N=288 / N=285) y reconstrucción BADS (N=288)
      ↓
Transformaciones y puntuaciones (EROS8_Total, F1 [5 ítems], F2 [3 ítems ya recodificados])
      ↓
Análisis psicométricos y estadísticos:
  - Sensibilidad de codificación [fase2/01_codificacion_y_sensibilidad.R]
  - AFE (policóricas + ML + oblimin) y AFC/ESEM [fase2/02_analisis_factorial.R]
  - AFC multi-estimador (WLSMV, ULSMV, MLR) y sensibilidad a ceros [fase3/01_afc_y_ceros_f3.R]
  - Fiabilidad (α, ω, bootstrap 1000) y Test-Retest (ICC, Bland-Altman, ventanas) [fase2/03, fase3/03]
  - Correlaciones EROS-8 × BADS (Pearson, Spearman, FDR, Cook > 4/n) [fase2/04, fase3/03]
  - IRT GRM por subescala y 2D-GRM (mirt, M2) [fase2/05, fase3/02]
      ↓  [scripts/R/fase4_figuras/generar_figuras_manuscrito.R]
Tablas (T01..T20, T_F3_02..T_F3_13) y Figuras (1–4, S1–S3)
      ↓
Resultados reportados en Manuscrito_EROS8_anonimizado.docx
```

## Correspondencia original ↔ copia adaptada

Todos los scripts originales permanecen intactos en sus carpetas de origen (`Validacion EROS/`). Las copias de trabajo en `scripts/R/` sustituyeron exclusivamente rutas absolutas de usuario/unidad mediante `scripts/R/common_paths.R` (`resolve_eros_paths()`), manteniendo sin cambios la lógica estadística, estimadores, filtros y semillas (`set.seed(2026)`).
