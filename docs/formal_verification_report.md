# Informe de Verificación Formal (Lean 4.28.0 + Mathlib)

**Archivo formal:** `formal/lean/ErosFormal.lean`  
**Configuración:** `formal/lean/lean-toolchain` (`leanprover/lean4:v4.28.0`), `formal/lean/lakefile.toml` (`mathlib` `v4.28.0`).  
**Aporte de Mathlib:** Se utilizaron `Mathlib.Algebra.Order.BigOperators.Group.Finset` (`Finset.sum_le_sum`, `Finset.sum_const`) y `Mathlib.Data.Fintype.Fin` (`Fintype (Fin n)`) para demostrar el teorema general de acotamiento sobre sumas finitas (`sum_bounds`), evitando duplicar pruebas por número de ítems.

## Propiedades demostradas (sin `sorry` ni `axiom` adicionales)

1. **`sum_bounds`:** Para cualquier conjunto finito `s` y función `x` acotada en `[a, b]`, `(s.card : ℤ) * a ≤ ∑ i ∈ s, x i ≤ (s.card : ℤ) * b`.
2. **`erosF1_bounds` y `erosF2_bounds`:** Para reactivos Likert `1..4`, `5 ≤ erosF1 x ≤ 20` (5 ítems) y `3 ≤ erosF2 y ≤ 12` (3 ítems).
3. **`eros8Total_bounds`:** `8 ≤ eros8Total x y ≤ 32` y aditividad exacta `eros8Total x y = erosF1 x + erosF2 y`.
4. **`invertLikert4_bounds`, `invertLikert4_involutive`, `invertLikert4_antitone`:** La recodificación `5 - v` preserva el dominio `[1, 4]`, es involutiva (`invertLikert4 (invertLikert4 v) = v`) y es antítona (invierte el orden). Esto formaliza por qué una doble inversión sobre datos ya invertidos en captura revierte la dirección del constructo.
5. **`badsTotalKanter_bounds`, `badsTotalKanter_monotone_act`, `badsTotalKanter_antitone_evit`:** La fórmula `Act + (48 - Evit) + (30 - Trab) + (30 - Soc)` está acotada en `[0, 150]`, es monótona creciente en `Act` y decreciente en `Evit`.

## Distinción de niveles de evidencia

- **Propiedad matemática demostrada:** Los teoremas en `ErosFormal.lean` son pruebas formales verificadas por el kernel de Lean 4 sobre especificaciones matemáticas enteras (`ℤ`).
- **Correspondencia con R y validación empírica:** Se verifican por separado mediante inspección de `00_datos_f3.R` y ejecución de `tests/unit/test_scoring_and_bounds.R` y `tests/regression/test_regression_against_baseline.R`.
