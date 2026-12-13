# 02_irt_f3.R — Evaluación exhaustiva de viabilidad IRT (GRM): diagnóstico de M2=NA, escala 1-4 vs 0-4, modelos por subescala y 2D
if (!exists("df_f3")) source(if (file.exists("scripts/R/fase3/00_datos_f3.R")) "scripts/R/fase3/00_datos_f3.R" else "00_datos_f3.R")
if (nzchar(DIR_F2_RLIB)) .libPaths(c(DIR_F2_RLIB, .libPaths()))
suppressPackageStartupMessages({ library(mirt); library(ggplot2) })
set.seed(2026)

d8_raw <- df_f3[, e8_cols]; names(d8_raw) <- sub("^EROS_", "", names(d8_raw))
# Datos en escala original real 1-4 (0 tratado como NA -> N=288 excluyendo ID 88; y N=285 casos completos)
d8_1a4_na   <- d8_raw[!df_f3$todo_cero, , drop = FALSE]; d8_1a4_na[d8_1a4_na == 0] <- NA
d8_1a4_comp <- d8_raw[df_f3$n_ceros_E8 == 0, , drop = FALSE]

f1 <- c("P1", "P3", "P4", "P8", "P10")
f2 <- c("P2", "P5", "P9")

diag_mirt <- function(mod, dat, nombre) {
  conv <- extract.mirt(mod, "converged")
  it_n <- ncol(dat)
  ncat <- length(unique(na.omit(unlist(dat))))
  m2 <- tryCatch(M2(mod, na.rm = TRUE), error = function(e) list(err = conditionMessage(e)))
  m2_ok <- is.data.frame(m2)
  data.frame(
    Modelo = nombre,
    N = nrow(dat),
    N_items = it_n,
    Categorias = ncat,
    Convergio = conv,
    M2_calculable = m2_ok,
    M2 = if (m2_ok) round(m2$M2, 2) else NA,
    df = if (m2_ok) m2$df else NA,
    p_M2 = if (m2_ok) signif(m2$p, 3) else NA,
    RMSEA_M2 = if (m2_ok) round(m2$RMSEA, 3) else NA,
    CFI_M2 = if (m2_ok) round(m2$CFI, 3) else NA,
    Motivo_o_Error = if (m2_ok) "OK" else paste0("No estimable: ", m2$err),
    Fiab_marginal = tryCatch(paste(round(marginal_rxx(mod), 3), collapse = " / "), error = function(e) "N/A (2D)")
  )
}

# 1. Modelos en escala real 1-4 (casos completos N=285 y FIML N=288)
grm_f1_285  <- mirt(d8_1a4_comp[, f1], model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)
grm_f2_285  <- mirt(d8_1a4_comp[, f2], model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)
mod_2d_spec <- "F1 = 1,3,4,6,8\nF2 = 2,5,7\nCOV = F1*F2" # orden en d8: P1(1),P2(2),P3(3),P4(4),P5(5),P8(6),P9(7),P10(8)
grm_2d_285  <- mirt(d8_1a4_comp, model = mod_2d_spec, itemtype = "graded", SE = TRUE, verbose = FALSE)
grm_2d_288  <- mirt(d8_1a4_na,   model = mod_2d_spec, itemtype = "graded", SE = TRUE, verbose = FALSE)
grm_1d_285  <- mirt(d8_1a4_comp, model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)
# Comparación con datos 0-4 (Fase 2) para diagnosticar el M2=NA
grm_f1_04   <- mirt(d8_raw[, f1], model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)

tab_diag <- rbind(
  diag_mirt(grm_f1_04,   d8_raw[, f1],        "F1 unidim (escala 0-4 con 14 ceros, N=289)"),
  diag_mirt(grm_f1_285,  d8_1a4_comp[, f1],   "F1 unidim (escala 1-4 estricto, N=285)"),
  diag_mirt(grm_f2_285,  d8_1a4_comp[, f2],   "F2 unidim (escala 1-4 estricto, N=285)"),
  diag_mirt(grm_1d_285,  d8_1a4_comp,         "Total 1D violado (escala 1-4 estricto, N=285)"),
  diag_mirt(grm_2d_285,  d8_1a4_comp,         "EROS-8 Bidimensional 2D-GRM (escala 1-4, N=285)"),
  diag_mirt(grm_2d_288,  d8_1a4_na,           "EROS-8 Bidimensional 2D-GRM (FIML 0->NA, N=288)")
)
write.csv(tab_diag, file.path(DIR_F3, "T_F3_07_diagnostico_IRT_M2_y_modelos.csv"), row.names = FALSE)

# 2. Parámetros con Errores Estándar (F1 y F2 en escala 1-4, N=285)
extraer_pars_se <- function(mod, nombre) {
  cf <- coef(mod, IRTpars = TRUE, printSE = TRUE)
  items <- setdiff(names(cf), "GroupPars")
  rows <- lapply(items, function(it) {
    m <- cf[[it]]
    est <- m["par", ]
    se  <- m["SE", ]
    data.frame(
      Modelo = nombre, Item = it,
      a = round(est["a"], 3), SE_a = round(se["a"], 3),
      b1 = round(est["b1"], 3), SE_b1 = round(se["b1"], 3),
      b2 = round(est["b2"], 3), SE_b2 = round(se["b2"], 3),
      b3 = round(est["b3"], 3), SE_b3 = round(se["b3"], 3),
      row.names = NULL
    )
  })
  do.call(rbind, rows)
}
tab_irt_se <- rbind(
  extraer_pars_se(grm_f1_285, "F1 GRM (escala 1-4, N=285)"),
  extraer_pars_se(grm_f2_285, "F2 GRM (escala 1-4, N=285)")
)
write.csv(tab_irt_se, file.path(DIR_F3, "T_F3_08_parametros_SE_IRT_1a4.csv"), row.names = FALSE)

# Parámetros 2D-GRM (pendientes a1, a2 y umbrales d1..d3 + correlación F1-F2)
cf2d <- coef(grm_2d_285, simplify = TRUE)
par2d <- as.data.frame(round(cf2d$items, 3))
par2d$Item <- rownames(par2d)
write.csv(par2d, file.path(DIR_F3, "T_F3_09_parametros_2D_GRM_N285.csv"), row.names = FALSE)

# Figuras IRT (ICC de F1 y F2 + Información del test en escala 1-4)
png(file.path(DIR_FIG, "F_F3_01_ICC_F1_escala_1a4.png"), width = 1800, height = 1200, res = 220)
print(plot(grm_f1_285, type = "trace", main = "Curvas Características de los Ítems — F1 (escala 1-4, N = 285)"))
dev.off()

png(file.path(DIR_FIG, "F_F3_02_ICC_F2_escala_1a4.png"), width = 1800, height = 1000, res = 220)
print(plot(grm_f2_285, type = "trace", main = "Curvas Características de los Ítems — F2 (escala 1-4, N = 285)"))
dev.off()

theta <- matrix(seq(-4, 4, length.out = 200))
df_inf <- data.frame(theta = as.numeric(theta), F1 = testinfo(grm_f1_285, theta), F2 = testinfo(grm_f2_285, theta))
p_inf <- ggplot(df_inf, aes(x = theta)) +
  geom_line(aes(y = F1, color = "Factor 1 (Social, 5 ítems)"), linewidth = 1) +
  geom_line(aes(y = F2, color = "Factor 2 (Negativo, 3 ítems)"), linewidth = 1) +
  scale_color_manual(values = c("Factor 1 (Social, 5 ítems)" = "#1b4f72", "Factor 2 (Negativo, 3 ítems)" = "#d35400")) +
  labs(title = "Función de información del test (GRM en escala 1–4, N = 285)",
       x = expression(theta ~ "(rasgo latente)"), y = "Información I(θ)", color = "") +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
ggsave(file.path(DIR_FIG, "F_F3_03_informacion_IRT_1a4.png"), p_inf, width = 7, height = 4.5, dpi = 300)

print(tab_diag)
print(tab_irt_se)
print(round(cf2d$cov, 3))
