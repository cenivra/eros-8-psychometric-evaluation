# Protocolo de Reproducibilidad

## 1. Requisitos previos
- R 4.6.1 o 4.6.2 con los paquetes listados en `environment/R/install_packages.R`.
- Python ≥ 3.11 para pruebas de integridad y verificación SHA-256.
- Acceso autorizado a los archivos Excel originales (`BADS_EROS.xlsx` y registro quincenal).

## 2. Configuración local (sin modificar el repositorio)
```powershell
$env:EROS_MAESTRA_PATH  = "RUTA\A\BADS_EROS.xlsx"
$env:EROS_REGISTRO_PATH = "RUTA\A\Registro Quincenal BADS EROS ATQ.xlsx"
# Opcional si se usa biblioteca R aislada:
$env:EROS_RLIB_PATH     = "RUTA\A\r_lib"
```
Alternativamente, copie `config/paths.example.toml` a `config/paths.local.toml` y edite las rutas localmente.

## 3. Ejecución secuencial desde la raíz del repositorio
```powershell
Rscript scripts/R/fase2/run_all.R
Rscript scripts/R/fase3/run_fase3.R
Rscript scripts/R/fase4_figuras/generar_figuras_manuscrito.R
```

## 4. Verificación automatizada
```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
Rscript tests/regression/test_regression_against_baseline.R
python tests/integrity/test_repo_integrity.py
```
