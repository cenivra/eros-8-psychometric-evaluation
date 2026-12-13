# Repositorio de Análisis Reproducible — Validación EROS-8 en TUS

Repositorio auditado para la reproducción computacional, trazabilidad SHA-256 y verificación formal de los análisis psicométricos del estudio de validación de la **Environmental Reward Observation Scale (EROS-8)** en adultos mexicanos en tratamiento residencial por trastornos por uso de sustancias (TUS).

---

## Estructura del repositorio

```text
Repositorio_Analisis_EROS/
├── config/                 # Plantilla portable de rutas (paths.example.toml)
├── data/                   # Documentación de acceso restringido y pruebas sintéticas
├── scripts/R/              # Copias adaptadas (sin rutas personales) + common_paths.R
│   ├── exploratory/        # Copia adaptada del script exploratorio histórico (EROS.R)
│   ├── fase2/              # Pipeline Fase 2 (T01..T20)
│   ├── fase3/              # Pipeline Fase 3 (T_F3_02..T_F3_13, 08_RESULTADOS_FINALES)
│   └── fase4_figuras/      # Generación de figuras principales (1–4) y suplementarias
├── environment/R/          # Especificación de paquetes R y registros sessionInfo()
├── tests/                  # Pruebas unitarias, integración, regresión e integridad
├── formal/lean/            # Formalización matemática en Lean 4.28.0 + Mathlib
├── outputs/
│   ├── baseline/           # Salidas agregadas preservadas de la línea base
│   ├── reproduced/         # Salidas locales de nueva ejecución (ignoradas en Git)
│   └── comparisons/        # Comparación numérica baseline vs. reproduced
├── provenance/             # Manifiestos SHA-256, huellas de datos y logs de ejecución
└── docs/                   # Inventario, trazabilidad, protocolo, validación, Lean y Ponytail
```

## Requisitos

- **R ≥ 4.6.1** (línea base original ejecutada en **R 4.6.2**, `lavaan 0.7-3`, `psych 2.6.9`, `mirt 1.48`, `boot 1.3-32`). Instalar dependencias con `Rscript environment/R/install_packages.R`.
- **Python ≥ 3.11** (para scripts de integridad y comparación SHA-256).
- **Lean 4.28.0 + Mathlib** (opcional, para verificar `formal/lean/ErosFormal.lean`).

## Ubicación de los datos (acceso restringido)

Los archivos clínicos originales (`BADS_EROS.xlsx` y el registro quincenal longitudinal) **no se incluyen en el repositorio**. Para ejecutar los análisis:

1. Copie `config/paths.example.toml` a `config/paths.local.toml` (ignorado por Git) o defina las variables de entorno:
   - `EROS_MAESTRA_PATH`
   - `EROS_REGISTRO_PATH`
   - `EROS_RLIB_PATH` (opcional)
2. Verifique sus archivos contra `provenance/manifests/dataset_fingerprints.csv`.

## Secuencia de ejecución

Desde la raíz de `Repositorio_Analisis_EROS`:

```powershell
Rscript scripts/R/fase2/run_all.R
Rscript scripts/R/fase3/run_fase3.R
Rscript scripts/R/fase4_figuras/generar_figuras_manuscrito.R
```

Los resultados se escriben en `outputs/reproduced/` y los registros de sesión en `provenance/execution_logs/`.

## Ejecución de pruebas y verificación de hashes

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
Rscript tests/regression/test_regression_against_baseline.R
python tests/integrity/test_repo_integrity.py
```

## Alcance de la formalización Lean

`formal/lean/ErosFormal.lean` demuestra teoremas deterministas sobre acotamiento de sumas Likert (`sum_bounds`), dominio de `EROS8_F1` (`[5, 20]`), `EROS8_F2` (`[3, 12]`), `EROS8_Total` (`[8, 32]`), involución y antitonicidad de la recodificación inversa (`invertLikert4`), y dominio/monotonicidad de `BADS_Total_Kanter` (`[0, 150]`). La correspondencia con R y la validez empírica se verifican aparte mediante pruebas automatizadas.

## Licencia y restricciones de distribución

La licencia de código y datos aún está **pendiente de definición por la autoría**. Los datos clínicos originales permanecen restringidos conforme a las declaraciones éticas del manuscrito.
