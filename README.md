# Repositorio de Análisis Reproducible — Validación de EROS-8

Este repositorio documenta y reproduce los análisis psicométricos de la
**Environmental Reward Observation Scale**, versión de ocho reactivos
(**EROS-8**), en adultos mexicanos en tratamiento residencial por trastornos
por uso de sustancias (TUS).

Su propósito es conservar una ruta verificable entre:

- los datos protegidos originales;
- los scripts adaptados y reproducibles;
- las tablas y figuras agregadas preservadas;
- las comprobaciones estadísticas y de integridad;
- la formalización matemática determinista;
- el registro de decisiones, desviaciones y trazabilidad.

> [!IMPORTANTE]
> Este repositorio no distribuye datos clínicos ni identificadores de
> participantes. Los archivos originales permanecen fuera del Git y deben
> proporcionarse localmente con autorización institucional.

## Contenido principal

| Ruta | Función |
|---|---|
| [`config/`](config/) | Plantilla portátil de rutas y configuración local ignorada por Git. |
| [`data/`](data/) | Política de acceso a datos; incluye documentación, pero no conjuntos clínicos. |
| [`scripts/R/`](scripts/R/) | Código reproducible organizado por fase, infraestructura de rutas y script histórico adaptado. |
| [`environment/R/`](environment/R/) | Instalador de los paquetes R utilizados por los análisis. |
| [`outputs/baseline/`](outputs/baseline/) | Resultados agregados preservados de la línea base. |
| [`outputs/reproduced/`](outputs/reproduced/) | Resultados locales generados por una nueva ejecución; excluidos de Git. |
| [`outputs/comparisons/`](outputs/comparisons/) | Comparación pública entre resultados de línea base y reproducción. |
| [`provenance/`](provenance/) | Huellas SHA-256, manifiestos de datos/resultados y registros de ejecución. |
| [`tests/`](tests/) | Pruebas unitarias, de integración, regresión e integridad. |
| [`formal/lean/`](formal/lean/) | Formalización Lean 4 de acotamientos y propiedades deterministas. |
| [`docs/`](docs/) | Inventario, protocolo, trazabilidad, validación, manuscrito y decisiones técnicas. |
| [`CITATION.cff`](CITATION.cff) | Metadatos de citación del repositorio. |

## Mapa de ejecución

```text
Datos protegidos locales
        │
        ▼
common_paths.R + configuración local
        │
        ├── Fase 2: codificación, análisis factorial, fiabilidad,
        │            test-retest, relaciones, IRT e invarianza
        │                   │
        │                   └──> outputs/reproduced/fase2_tables/
        │
        ├── Fase 3: AFC definitiva, sensibilidad a ceros, M2,
        │            2D-GRM, fiabilidad y estabilidad longitudinal
        │                   │
        │                   └──> outputs/reproduced/fase3_tables/
        │
        └── Fase 4: figuras principales y suplementarias
                            │
                            └──> outputs/reproduced/fase4_figures/
```

El orquestador principal de Fase 2 es
[`scripts/R/fase2/run_all.R`](scripts/R/fase2/run_all.R); el de Fase 3 es
[`scripts/R/fase3/run_fase3.R`](scripts/R/fase3/run_fase3.R). Las figuras se
generan con
[`scripts/R/fase4_figuras/generar_figuras_manuscrito.R`](scripts/R/fase4_figuras/generar_figuras_manuscrito.R).

## Alcance y componentes analizados

### Fase 2

La Fase 2 conserva el desarrollo psicométrico completo:

1. carga y construcción de la base analítica;
2. codificación Likert y sensibilidad de recodificaciones;
3. análisis factorial exploratorio y confirmatorio;
4. consistencia interna y estabilidad test-retest;
5. relaciones EROS-8/BADS;
6. modelos IRT GRM, diagnóstico M2 y análisis descriptivo por sexo.

Los 20 productos CSV preservados corresponden a `T01`–`T20` dentro de
[`outputs/baseline/fase2_tables/`](outputs/baseline/fase2_tables/).

### Fase 3

La Fase 3 incorpora el cierre reproducible con:

- AFC ordinal con estimadores alternativos;
- análisis de sensibilidad a ceros espurios;
- diagnóstico M2 y comparación de modelos IRT;
- modelos GRM uni- y bidimensionales;
- sensibilidad de fiabilidad e intervalos test-retest;
- correlaciones longitudinales y con BADS.

Los productos agregados disponibles están en
[`outputs/baseline/fase3_tables/`](outputs/baseline/fase3_tables/).
La tabla de casos de nivel individual no se distribuye.

### Fase 4

La Fase 4 genera las cuatro figuras principales del manuscrito y sus versiones
suplementarias. Las figuras preservadas están en
[`outputs/baseline/fase4_figures/`](outputs/baseline/fase4_figures/).

## Estructura detallada

```text
Repositorio_Analisis_EROS/
├── CITATION.cff
├── README.md
├── config/
│   └── paths.example.toml
├── data/
│   └── README.md
├── docs/
│   ├── ai_prompts_summary.md
│   ├── analysis_inventory.md
│   ├── decisions_and_deviations.md
│   ├── formal_verification_report.md
│   ├── manuscript_correspondence.md
│   ├── ponytail_review.md
│   ├── reproducibility_protocol.md
│   ├── script_traceability.md
│   └── validation_report.md
├── environment/R/
│   └── install_packages.R
├── formal/lean/
│   ├── ErosFormal.lean
│   ├── lakefile.toml
│   └── lean-toolchain
├── outputs/
│   ├── baseline/
│   │   ├── fase2_tables/
│   │   ├── fase3_tables/
│   │   └── fase4_figures/
│   ├── comparisons/
│   └── reproduced/             # Exclusión local por .gitignore
├── provenance/
│   ├── execution_logs/
│   ├── hashes/
│   └── manifests/
├── scripts/R/
│   ├── common_paths.R
│   ├── exploratory/
│   ├── fase2/
│   ├── fase3/
│   └── fase4_figuras/
└── tests/
    ├── unit/
    ├── integration/
    ├── regression/
    └── integrity/
```

## Requisitos del entorno

- **R:** 4.6.1 o posterior para la reproducción disponible.
- **Python:** 3.11 o posterior para las pruebas de integridad.
- **Lean 4.28.0 + Mathlib v4.28.0:** únicamente para verificaciones formales.
- **Paquetes R principales:** `readxl`, `dplyr`, `tidyr`, `psych`, `lavaan`,
  `mirt`, `boot`, `ggplot2`, `gridExtra`, `openxlsx` y `GPArotation`.

Instale los paquetes R con:

```powershell
Rscript environment/R/install_packages.R
```

La línea base documentada se ejecutó en R 4.6.2 con `lavaan 0.7-3`,
`psych 2.6.9`, `mirt 1.48` y `boot 1.3-32`. Una reproducción disponible se
comparó con R 4.6.1, `lavaan 0.6-21`, `psych 2.6.5`, `mirt 1.48` y
`boot 1.3-32`. Consulte las diferencias conocidas en
[`docs/validation_report.md`](docs/validation_report.md).

## Datos protegidos

Los siguientes datos no están incluidos:

- `BADS_EROS.xlsx`;
- el registro quincenal longitudinal con hoja `EROS`;
- tablas individuales o con identificadores participantes;
- datos personales, cuasi-identificadores o archivos `.xlsx`/`.jasp`.

Configure el acceso local de una de estas dos maneras:

1. copie [`config/paths.example.toml`](config/paths.example.toml) como
   `config/paths.local.toml`, reemplazando los ejemplos por rutas locales;
2. defina las variables de entorno `EROS_MAESTRA_PATH`,
   `EROS_REGISTRO_PATH` y, opcionalmente, `EROS_RLIB_PATH`.

La resolución de rutas se concentra en
[`scripts/R/common_paths.R`](scripts/R/common_paths.R). Ese archivo busca la raíz
del repositorio y evita rutas personales dentro del código versionado.

Las huellas esperadas de los datos están registradas en
[`provenance/manifests/dataset_fingerprints.csv`](provenance/manifests/dataset_fingerprints.csv).
No trate esta tabla como sustituto de control de acceso: los datos individuales
solo deben utilizarse con autorización.

## Ejecución reproducible

Ejecute los pasos desde la raíz del repositorio:

```powershell
# 1. Instalar dependencias
Rscript environment/R/install_packages.R

# 2. Ejecutar Fase 2
Rscript scripts/R/fase2/run_all.R

# 3. Ejecutar Fase 3
Rscript scripts/R/fase3/run_fase3.R

# 4. Generar figuras
Rscript scripts/R/fase4_figuras/generar_figuras_manuscrito.R
```

Los resultados se escriben en `outputs/reproduced/` y los registros de sesión
en `provenance/execution_logs/`. Las ejecuciones locales no deben distribuirse
si contienen datos derivados con riesgo de reidentificación.

## Pruebas y verificación

Las pruebas siguientes pueden ejecutarse desde la raíz o mediante rutas
absolutas:

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/integration/test_pipeline_synthetic.R
Rscript tests/regression/test_regression_against_baseline.R
python tests/integrity/test_repo_integrity.py
```

Cobertura principal:

| Prueba | Qué verifica |
|---|---|
| [`test_scoring_and_bounds.R`](tests/unit/test_scoring_and_bounds.R) | Límites Likert/EROS-8, inversión, ceros y fórmula BADS. |
| [`test_pipeline_synthetic.R`](tests/integration/test_pipeline_synthetic.R) | Generación temporal de un fixture sintético y flujo básico de lectura/puntuación. |
| [`test_regression_against_baseline.R`](tests/regression/test_regression_against_baseline.R) | Coincidencia o equivalencia numérica contra tablas agregadas preservadas. |
| [`test_repo_integrity.py`](tests/integrity/test_repo_integrity.py) | Integridad de originales, ausencia de rutas personales y ausencia de archivos privados conocidos. |

La prueba de regresión exige dimensiones iguales, permite seis diferencias
publicadas por cambios de versión o permutaciones y usa una tolerancia
numérica de `2 × 10⁻³`. La clasificación detallada está en
[`docs/validation_report.md`](docs/validation_report.md).

## Trazabilidad y procedencia

La procedencia se conserva mediante cuatro tipos de evidencia:

- [`provenance/manifests/original_scripts_manifest.csv`](provenance/manifests/original_scripts_manifest.csv):
  identifica 14 scripts originales y sus huellas iniciales;
- [`provenance/manifests/dataset_fingerprints.csv`](provenance/manifests/dataset_fingerprints.csv):
  registra las huellas de los dos conjuntos externos protegidos;
- [`provenance/manifests/results_manifest.csv`](provenance/manifests/results_manifest.csv):
  conserva huellas históricas de resultados, incluidos productos retirados;
- [`provenance/hashes/sha256_manifest.csv`](provenance/hashes/sha256_manifest.csv):
  documenta comprobaciones SHA-256 del repositorio.

Los detalles de correspondencia script–tabla–figura están en
[`docs/script_traceability.md`](docs/script_traceability.md).

## Formalización Lean

[`formal/lean/ErosFormal.lean`](formal/lean/ErosFormal.lean) demuestra propiedades
deterministas de las fórmulas utilizadas en el repositorio:

- acotamiento de sumas Likert;
- dominio de `EROS8_F1`, `EROS8_F2` y `EROS8_Total`;
- involución y antitonicidad de `invertLikert4`;
- dominio y monotonicidad de `BADS_Total_Kanter`.

Las pruebas Lean complementan, pero no sustituyen, las comprobaciones empíricas
de los datos. Consulte
[`docs/formal_verification_report.md`](docs/formal_verification_report.md).

## Documentación

Empezar por:

- [`docs/analysis_inventory.md`](docs/analysis_inventory.md): inventario completo.
- [`docs/reproducibility_protocol.md`](docs/reproducibility_protocol.md):
  preparación del entorno y ejecución paso a paso.
- [`docs/validation_report.md`](docs/validation_report.md): comparación con la
  línea base y criterios de aceptación.
- [`docs/manuscript_correspondence.md`](docs/manuscript_correspondence.md):
  correspondencia entre cifras, tablas y figuras del manuscrito.
- [`docs/decisions_and_deviations.md`](docs/decisions_and_deviations.md):
  decisiones técnicas y desviaciones documentadas.
- [`docs/ponytail_review.md`](docs/ponytail_review.md): revisión de
  reproducibilidad y auditoría estructural.

## Privacidad y contribuciones

Antes de preparar un cambio:

1. confirme que no se añadieron datos clínicos, archivos `.xlsx`, `.jasp`,
   registros individuales o rutas locales;
2. revise `git status` y la salida de `.gitignore`;
3. ejecute `python tests/integrity/test_repo_integrity.py`;
4. conserve `outputs/reproduced/` y `config/paths.local.toml` fuera de Git;
5. no registre rutas personales en código, documentación o resultados.

## Estado actual y limitaciones

- Los resultados públicos son agregados y no incluyen registros individuales.
- No hay datos clínicos dentro del repositorio.
- La reproducción depende de datos externos y del entorno local de R.
- No se proporciona un bloqueador completo de paquetes mediante contenedor
  o `renv`.
- Las diferencias entre versiones pueden afectar criterios sensibles o cifras
  redondeadas.
- El repositorio documenta reproducibilidad computacional; no constituye una
  revisión independiente de validez clínica.

## Cita y licencia

Los metadatos de citación están en [`CITATION.cff`](CITATION.cff). La licencia
establecida en ese archivo es **CC-BY-NC-ND-4.0**. Para usos fuera de sus
términos o para solicitar acceso a datos protegidos, consulte a la autoría del
estudio y siga las restricciones éticas aplicables.
