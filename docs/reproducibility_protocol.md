# Protocolo de reproducibilidad

Este protocolo describe cómo reconstruir las tablas y figuras agregadas del proyecto
sin incorporar datos clínicos individuales al control de versiones.

> [!IMPORTANT]
> Los archivos originales protegidos no forman parte del repositorio. Su uso requiere
> autorización, acceso local y cumplimiento de las reglas éticas aplicables al
> estudio.

## Alcance

La reproducción comprende:

1. carga y codificación de los datos;
2. análisis psicométricos de las fases 2 y 3;
3. generación de figuras;
4. comparación de resultados reproducidos con la línea base agregada;
5. comprobación de integridad del repositorio.

Los datos individuales pueden contener información sensible y no deben
publicarse en GitHub ni copiarse a `outputs/reproduced/`.

## Requisitos

| Componente | Versión o requisito |
|---|---|
| R | `>= 4.6.1`; la línea base original utilizó R `4.6.2` |
| Python | `>= 3.11` |
| Paquetes R | Lista en [`environment/R/install_packages.R`](../environment/R/install_packages.R) |
| Datos clínicos | Acceso autorizado a BADS_EROS.xlsx y al registro longitudinal |

Las versiones exactas utilizadas en la línea base y en la reproducción disponible
se documentan en el [Informe de validación](validation_report.md). El proyecto no
utiliza actualmente un bloqueo completo de todas las versiones de paquetes.

## Preparación del entorno R

Desde la raíz del repositorio:

```powershell
Rscript environment/R/install_packages.R
```

El script instala únicamente los paquetes requeridos que no estén disponibles.
Para reproducibilidad más estricta, registre en el entorno de ejecución:

- versión de R;
- versiones de `lavaan`, `psych`, `mirt`, `boot` y demás paquetes cargados;
- fecha y equipo de ejecución;
- rutas utilizadas;
- huellas del conjunto de datos.

## Configuración de datos protegidos

Configure rutas locales mediante variables de entorno:

```powershell
$env:EROS_MAESTRA_PATH  = "C:\ruta\protegida\BADS_EROS.xlsx"
$env:EROS_REGISTRO_PATH = "C:\ruta\protegida\Registro_Quincenal_BADS_EROS_ATQ.xlsx"
$env:EROS_RLIB_PATH     = "C:\ruta\opcional\r_lib"
```

`EROS_RLIB_PATH` es opcional. Si no se utiliza, R empleará las bibliotecas configuradas
normalmente en el equipo.

Alternativamente:

1. copie [`config/paths.example.toml`](../config/paths.example.toml) como
   `config/paths.local.toml`;
2. sustituya las rutas de ejemplo por rutas locales;
3. no incluya este archivo en Git.

La resolución de rutas se implementa en
[`scripts/R/common_paths.R`](../scripts/R/common_paths.R).

Antes de ejecutar, compruebe que los archivos protegidos coincidan con
[`dataset_fingerprints.csv`](../provenance/manifests/dataset_fingerprints.csv).
Las huellas permiten detectar cambios accidentales, pero no sustituyen los controles
de acceso ni el consentimiento de difusión.

## Ejecución reproducible

Ejecute los componentes desde la raíz del repositorio en el siguiente orden:

```powershell
Rscript scripts/R/fase2/run_all.R
Rscript scripts/R/fase3/run_fase3.R
Rscript scripts/R/fase4_figuras/generar_figuras_manuscrito.R
```

### Fase 2

[`run_all.R`](../scripts/R/fase2/run_all.R) ejecuta:

- preparación de datos y puntuación;
- sensibilidad de codificación;
- AFE, AFC y ESEM;
- fiabilidad y test-retest;
- relaciones EROS-8/BADS;
- IRT y resumen por sexo.

Genera CSV agregados y tablas locales en:

- [`outputs/reproduced/fase2_tables/`](../outputs/reproduced/fase2_tables);
- `TABLAS_FINALES_EROS8.xlsx`, excluido por `.gitignore`.

También registra el entorno en
`provenance/execution_logs/session_fase2.txt`.

### Fase 3

[`run_fase3.R`](../scripts/R/fase3/run_fase3.R) genera análisis de AFC, IRT,
fiabilidad y correlaciones en
[`outputs/reproduced/fase3_tables/`](../outputs/reproduced/fase3_tables).

La ejecución registra salida y `sessionInfo()` en
[`consola_fase3_reproduced.txt`](../provenance/execution_logs/consola_fase3_reproduced.txt).

### Figuras

El script de figuras escribe las figuras principales y suplementarias en
[`outputs/reproduced/fase4_figures/`](../outputs/reproduced/fase4_figures).
El script registra su entorno en
[`sessionInfo_figuras_reproduced.txt`](../provenance/execution_logs/sessionInfo_figuras_reproduced.txt).

## Pruebas sin datos clínicos

Las siguientes pruebas utilizan datos sintéticos o tablas agregadas y no requieren
el conjunto protegido:

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
python tests/integrity/test_repo_integrity.py
```

Estas pruebas comprueban límites de puntuación, manejo básico de datos, ausencia de
rutas personales y ausencia de archivos privados conocidos en el repositorio.

## Comparación con la línea base

Después de ejecutar las fases 2 y 3, compare las reproducciones con los resultados
agregados preservados:

```powershell
Rscript tests/regression/test_regression_against_baseline.R
```

La prueba compara tablas existentes en:

- [`outputs/baseline/fase2_tables/`](../outputs/baseline/fase2_tables);
- [`outputs/baseline/fase3_tables/`](../outputs/baseline/fase3_tables);
- [`outputs/reproduced/fase2_tables/`](../outputs/reproduced/fase2_tables);
- [`outputs/reproduced/fase3_tables/`](../outputs/reproduced/fase3_tables).

Las diferencias permitidas se limitan a tablas cuyos resultados pueden variar por
versiones de `lavaan` o `psych`. El resultado esperado y las diferencias conocidas
se describen en el [Informe de validación](validation_report.md).

## Controles de privacidad

Antes de compartir cambios:

1. confirme que no se añadieron archivos `.xlsx`, `.jasp`, datos brutos o registros
   individuales;
2. revise `git status` para detectar nuevos archivos fuera de `.gitignore`;
3. ejecute `python tests/integrity/test_repo_integrity.py`;
4. no confirme archivos locales con rutas protegidas;
5. conserve los datos individuales fuera del repositorio y de `outputs/reproduced/`.

Las reglas de exclusión se encuentran en [`.gitignore`](../.gitignore).

## Criterios de éxito

Una ejecución se considera reproducible a nivel agregado cuando:

- los scripts terminan sin errores;
- las tablas esperadas existen en `outputs/reproduced/`;
- los logs registran la fecha y el entorno;
- las pruebas sintéticas y unitarias pasan;
- la prueba de integridad no encuentra rutas personales ni datos privados;
- las diferencias frente a la línea base se encuentran dentro de las tolerancias
  documentadas.

Las diferencias estadísticas o de dependencia no explicadas deben revisarse y
documentarse antes de interpretar una reproducción como exitosa.

## Documentación relacionada

- [Validación y comparación](validation_report.md)
- [Decisiones técnicas y desviaciones](decisions_and_deviations.md)
- [Trazabilidad de scripts](script_traceability.md)
- [Correspondencia con el manuscrito](manuscript_correspondence.md)
