# test_scoring_and_bounds.R — Pruebas unitarias deterministas (sin datos reales)
# Verifica fórmulas de puntuación EROS-8, inversión Likert 1..4, manejo de ceros y BADS Kanter.

invert_likert4 <- function(x) 5 - x

# 1. Involución de recodificación
for (v in 1:4) {
  stopifnot(invert_likert4(v) >= 1, invert_likert4(v) <= 4)
  stopifnot(invert_likert4(invert_likert4(v)) == v)
}

# 2. Límites de EROS-8 sobre fixture sintético
set.seed(2026)
n_syn <- 30
syn_f1 <- matrix(sample(1:4, n_syn * 5, replace = TRUE), ncol = 5)
syn_f2 <- matrix(sample(1:4, n_syn * 3, replace = TRUE), ncol = 3)
f1_score <- rowSums(syn_f1)
f2_score <- rowSums(syn_f2)
tot_score <- f1_score + f2_score

stopifnot(all(f1_score >= 5 & f1_score <= 20))
stopifnot(all(f2_score >= 3 & f2_score <= 12))
stopifnot(all(tot_score >= 8 & tot_score <= 32))

# 3. Manejo de ceros espurios (0 -> NA)
x_with_zero <- c(3, 0, 4, 2, 1)
x_with_zero[x_with_zero == 0] <- NA
stopifnot(is.na(sum(x_with_zero, na.rm = FALSE)))

# 4. Fórmula BADS_Total_Kanter = Act + (48 - Evit) + (30 - Trab) + (30 - Soc)
bads_kanter <- function(act, evit, trab, soc) act + (48 - evit) + (30 - trab) + (30 - soc)
stopifnot(bads_kanter(0, 48, 30, 30) == 0)
stopifnot(bads_kanter(42, 0, 0, 0) == 150)
stopifnot(bads_kanter(20, 10, 5, 5) == 20 + 38 + 25 + 25)

cat("UNIT TESTS PASSED: scoring, bounds, inversion, zero-to-NA, BADS Kanter.\n")
