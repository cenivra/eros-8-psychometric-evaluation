# Verificación formal

Este documento describe la verificación matemática incluida en el repositorio para
las reglas deterministas de puntuación de EROS-8 y BADS-25.

> [!IMPORTANT]
> La verificación formal demuestra propiedades de las especificaciones matemáticas
> implementadas en Lean. No demuestra por sí sola validez psicométrica, corrección
> estadística, calidad de los datos ni correspondencia automática con cada ejecución
> empírica en R.

## Alcance

| Componente | Herramienta | Estado |
|---|---|---|
| Acotamiento y suma Likert | Lean 4.28.0 + Mathlib 4.28.0 | Formalmente especificado |
| Reversión Likert `5 - v` | Lean 4.28.0 + Mathlib 4.28.0 | Formalmente especificado |
| Puntuación BADS Kanter | Lean 4.28.0 + Mathlib 4.28.0 | Formalmente especificado |
| Correspondencia con R | Pruebas unitarias y de regresión | Verificación complementaria |
| Validez empírica | AFC, IRT y datos clínicos | Fuera del alcance de esta carpeta |

## Archivos principales

- [formal/lean/ErosFormal.lean](../formal/lean/ErosFormal.lean): especificaciones,
  definiciones y teoremas Lean.
- [formal/lean/lean-toolchain](../formal/lean/lean-toolchain): versión fija de Lean 4.
- [formal/lean/lakefile.toml](../formal/lean/lakefile.toml): nombre del paquete y
  versión fijada de Mathlib.
- [tests/unit/test_scoring_and_bounds.R](../tests/unit/test_scoring_and_bounds.R):
  comprobaciones deterministas de puntuación en R.
- [tests/regression/test_regression_against_baseline.R](../tests/regression/test_regression_against_baseline.R):
  comparación con los resultados agregados de línea base.

## Propiedades demostradas

El módulo [ErosFormal.lean](../formal/lean/ErosFormal.lean) contiene las siguientes
demostraciones. El archivo fuente no contiene declaraciones `sorry` ni `axiom`.

### Acotamiento de sumas

`sum_bounds` demuestra para cualquier conjunto finito `s` y función `x` que, si
todos los valores pertenecen a `[a, b]`, entonces:

```text
(card s) × a <= sum x <= (card s) × b
```

### EROS-8

Con reactivos Likert en `[1, 4]`:

- `erosF1_bounds`: `5 <= erosF1 x <= 20`, para cinco ítems.
- `erosF2_bounds`: `3 <= erosF2 y <= 12`, para tres ítems.
- `eros8Total_bounds`: `8 <= eros8Total x y <= 32`.
- `eros8Total x y = erosF1 x + erosF2 y`: suma aditiva exacta.

Estas propiedades describen el rango matemático de la puntuación; no establecen
por sí mismas la validez de la estructura bifactorial ni la calidad psicométrica.

### Recodificación Likert

La función `invertLikert4 v = 5 - v` satisface:

- conservación del dominio `[1, 4]`;
- involución: `invertLikert4 (invertLikert4 v) = v`;
- antitonicidad: si `u <= v`, entonces `invertLikert4 v <= invertLikert4 u`.

Esto permite verificar formalmente por qué una inversión adicional sobre datos ya
invertidos cambia nuevamente la dirección de la puntuación.

### BADS-25 según Kanter

La fórmula formalizada es:

```text
Act + (48 - Evit) + (30 - Trab) + (30 - Soc)
```

Las demostraciones establecen que el dominio es `[0, 150]`, que la puntuación
aumenta con `Act` y disminuye con `Evit`, bajo los límites especificados para cada
subescala.

## Relación con la implementación en R

Lean y R tienen niveles de evidencia diferentes:

1. **Lean:** verifica la estructura algebraica a partir de tipos enteros (`ℤ`) y
   premisas explícitas.
2. **R:** implementa las fórmulas y verifica ejemplos deterministas, límites y
   manejo de ceros.
3. **La evidencia empírica:** requiere datos, modelos y resultados separados de esta
   formalización.

Las pruebas unitarias cubren las inversiones Likert `1..4`, los límites de EROS-8,
el manejo de ceros y los extremos `0` y `150` de BADS Kanter. La prueba de
regresión compara las reproducciones con las tablas agregadas de línea base.

## Reproducir la verificación

Desde `formal/lean/`:

```powershell
lake update
lake build
```

Desde la raíz del repositorio:

```powershell
Rscript tests/unit/test_scoring_and_bounds.R
Rscript tests/regression/test_regression_against_baseline.R
```

Se recomienda ejecutar primero `lake build` para obtener una verificación completa
del kernel de Lean. Un mensaje de compilación sin errores confirma que todos los
teoremas y dependencias resuelven en el entorno fijado.

## Limitaciones

- Lean no verifica que los nombres de variables en R coincidan semánticamente con
  `act`, `evit`, `trab` y `soc`, ni que los datos clínicos hayan sido tratados
  correctamente.
- Las propiedades no incluyen ajustes, estimación psicométrica, intervalos de
  confianza, índices de ajuste, invarianza factorial ni validez predictiva.
- La correspondencia entre implementaciones debe comprobarse mediante las pruebas
  complementarias y revisión de código.
