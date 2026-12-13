import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Data.Fintype.Fin

/-!
# Formalización de propiedades matemáticas de puntuación EROS-8 y BADS-25

Este módulo formaliza las propiedades deterministas de dominio, acotamiento,
aditividad e involución de recodificación utilizadas en los scripts de R
(`scripts/R/fase3/00_datos_f3.R` y `scripts/R/fase2/00_config_y_datos.R`).

**Alcance:** Se demuestran propiedades matemáticas de las especificaciones.
La correspondencia con el código R y la validación empírica de los datos se
verifican mediante pruebas unitarias/regresión y auditoría de código.
-/

namespace ErosFormal

/-- Teorema general de acotamiento para una suma finita de reactivos en `[a, b]`. -/
theorem sum_bounds {ι : Type*} (s : Finset ι) (x : ι → ℤ) (a b : ℤ)
    (h : ∀ i ∈ s, a ≤ x i ∧ x i ≤ b) :
    (s.card : ℤ) * a ≤ ∑ i ∈ s, x i ∧ ∑ i ∈ s, x i ≤ (s.card : ℤ) * b := by
  constructor
  · calc
      (s.card : ℤ) * a = ∑ _i ∈ s, a := by simp [Finset.sum_const]
      _ ≤ ∑ i ∈ s, x i := Finset.sum_le_sum (fun i hi => (h i hi).1)
  · calc
      ∑ i ∈ s, x i ≤ ∑ _i ∈ s, b := Finset.sum_le_sum (fun i hi => (h i hi).2)
      _ = (s.card : ℤ) * b := by simp [Finset.sum_const]

/-- Puntuación del Factor 1 (5 reactivos en escala Likert 1..4). -/
def erosF1 (x : Fin 5 → ℤ) : ℤ := ∑ i : Fin 5, x i

/-- Puntuación del Factor 2 (3 reactivos en escala Likert 1..4). -/
def erosF2 (y : Fin 3 → ℤ) : ℤ := ∑ j : Fin 3, y j

/-- Puntuación total EROS-8 como suma aditiva de F1 y F2. -/
def eros8Total (x : Fin 5 → ℤ) (y : Fin 3 → ℤ) : ℤ := erosF1 x + erosF2 y

theorem erosF1_bounds (x : Fin 5 → ℤ) (hx : ∀ i, 1 ≤ x i ∧ x i ≤ 4) :
    5 ≤ erosF1 x ∧ erosF1 x ≤ 20 := by
  simpa [erosF1] using sum_bounds Finset.univ x 1 4 (fun i _ => hx i)

theorem erosF2_bounds (y : Fin 3 → ℤ) (hy : ∀ j, 1 ≤ y j ∧ y j ≤ 4) :
    3 ≤ erosF2 y ∧ erosF2 y ≤ 12 := by
  simpa [erosF2] using sum_bounds Finset.univ y 1 4 (fun j _ => hy j)

theorem eros8Total_bounds (x : Fin 5 → ℤ) (y : Fin 3 → ℤ)
    (hx : ∀ i, 1 ≤ x i ∧ x i ≤ 4) (hy : ∀ j, 1 ≤ y j ∧ y j ≤ 4) :
    8 ≤ eros8Total x y ∧ eros8Total x y ≤ 32 := by
  have h1 := erosF1_bounds x hx
  have h2 := erosF2_bounds y hy
  unfold eros8Total
  omega

/-- Recodificación inversa en escala Likert 1..4 (`5 - x`). -/
def invertLikert4 (v : ℤ) : ℤ := 5 - v

theorem invertLikert4_bounds (v : ℤ) (hv : 1 ≤ v ∧ v ≤ 4) :
    1 ≤ invertLikert4 v ∧ invertLikert4 v ≤ 4 := by
  unfold invertLikert4
  omega

theorem invertLikert4_involutive (v : ℤ) :
    invertLikert4 (invertLikert4 v) = v := by
  unfold invertLikert4
  omega

theorem invertLikert4_antitone {u v : ℤ} (h : u ≤ v) :
    invertLikert4 v ≤ invertLikert4 u := by
  unfold invertLikert4
  omega

/-- Puntuación total de BADS-25 según Kanter et al. (2007) implementada en `00_datos_f3.R`. -/
def badsTotalKanter (act evit trab soc : ℤ) : ℤ :=
  act + (48 - evit) + (30 - trab) + (30 - soc)

theorem badsTotalKanter_bounds (act evit trab soc : ℤ)
    (hAct : 0 ≤ act ∧ act ≤ 42)
    (hEvit : 0 ≤ evit ∧ evit ≤ 48)
    (hTrab : 0 ≤ trab ∧ trab ≤ 30)
    (hSoc : 0 ≤ soc ∧ soc ≤ 30) :
    0 ≤ badsTotalKanter act evit trab soc ∧ badsTotalKanter act evit trab soc ≤ 150 := by
  unfold badsTotalKanter
  omega

theorem badsTotalKanter_monotone_act {act1 act2 evit trab soc : ℤ} (h : act1 ≤ act2) :
    badsTotalKanter act1 evit trab soc ≤ badsTotalKanter act2 evit trab soc := by
  unfold badsTotalKanter
  omega

theorem badsTotalKanter_antitone_evit {act evit1 evit2 trab soc : ℤ} (h : evit1 ≤ evit2) :
    badsTotalKanter act evit2 trab soc ≤ badsTotalKanter act evit1 trab soc := by
  unfold badsTotalKanter
  omega

end ErosFormal
