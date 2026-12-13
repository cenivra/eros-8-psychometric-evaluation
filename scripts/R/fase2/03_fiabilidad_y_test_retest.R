# 03_fiabilidad_y_test_retest.R — Consistencia interna (con IC bootstrap) y estabilidad temporal EROS-8
source(file.path("G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES", "00_config_y_datos.R"))
suppressPackageStartupMessages({ library(psych); library(boot); library(ggplot2) })
set.seed(2026)

d8 <- df_analitica[, e8_cols]
names(d8) <- sub("^EROS_", "", names(d8))
f1 <- c("P1", "P3", "P4", "P8", "P10")
f2 <- c("P2", "P5", "P9")

# 1. Consistencia interna con IC 95% bootstrap (B = 1000)
boot_alpha <- function(dat, idx) {
  S <- cov(dat[idx, , drop = FALSE])
  k <- ncol(S)
  (k / (k - 1)) * (1 - sum(diag(S)) / sum(S))
}
boot_omega_1f <- function(dat, idx) {
  # Omega 1-factor vía fa(..., fm="ml") sobre matriz de correlaciones muestral (rápido y estable en bootstrap)
  d <- dat[idx, , drop = FALSE]
  f <- tryCatch(suppressWarnings(fa(d, nfactors = 1, fm = "ml", rotate = "none")), error = function(e) NULL)
  if (is.null(f)) return(NA)
  l <- as.numeric(f$loadings[, 1])
  u <- as.numeric(f$uniquenesses)
  sum(l)^2 / (sum(l)^2 + sum(u))
}
boot_ci <- function(dat, fn, B = 1000) {
  b <- boot(dat, fn, R = B)
  ci <- tryCatch(boot.ci(b, type = "perc")$percent[4:5], error = function(e) c(NA, NA))
  c(est = b$t0, lwr = ci[1], upr = ci[2])
}

calc_rel <- function(dat, nombre, notas_estructura) {
  a_ci  <- boot_ci(dat, boot_alpha, B = 1000)
  R_p   <- polychoric(dat)$rho
  a_ord <- psych::alpha(R_p, check.keys = FALSE)$total$raw_alpha
  o_poly <- suppressWarnings(psych::omega(R_p, nfactors = 1, plot = FALSE)$omega.tot)
  o_ci  <- boot_ci(dat, boot_omega_1f, B = 500)
  data.frame(
    Escala = nombre,
    N_items = ncol(dat),
    N = nrow(dat),
    Alpha_Cronbach = round(unname(a_ci["est"]), 3),
    Alpha_IC95 = sprintf("[%.3f, %.3f]", a_ci["lwr"], a_ci["upr"]),
    Alpha_Ordinal = round(a_ord, 3),
    Omega_1F_Poly = round(o_poly, 3),
    Omega_1F_ML = round(unname(o_ci["est"]), 3),
    Omega_ML_IC95 = sprintf("[%.3f, %.3f]", o_ci["lwr"], o_ci["upr"]),
    Nota = notas_estructura
  )
}

tab_rel <- rbind(
  calc_rel(d8,       "EROS-8 Total",            "Total 8 ítems (advertencia: estructura bidimensional; ver omega_total 2F)"),
  calc_rel(d8[, f1], "EROS-8 Factor 1 (Social)", "Subescala unidimensional (5 ítems)"),
  calc_rel(d8[, f2], "EROS-8 Factor 2 (Negativo)","Subescala unidimensional (3 ítems)")
)
# Omega total 2F (bifactorial exploratorio sobre policórica 8 ítems)
o2f <- suppressWarnings(psych::omega(polychoric(d8)$rho, nfactors = 2, plot = FALSE))
tab_rel$Omega_2F_Total <- c(round(o2f$omega.tot, 3), NA, NA)
tab_rel$Omega_h_2F     <- c(round(o2f$omega_h, 3),   NA, NA)
write.csv(tab_rel, file.path(DIR_TABLAS, "T11_fiabilidad_consistencia_interna_EROS8.csv"), row.names = FALSE)

# Estadísticos ítem-total (EROS-8)
al_d8 <- psych::alpha(d8, check.keys = FALSE)
tab_it_rel <- data.frame(
  Item = rownames(al_d8$item.stats),
  Factor = ifelse(rownames(al_d8$item.stats) %in% f1, "F1_Social", "F2_Negativo"),
  Media = round(al_d8$item.stats$mean, 3),
  DE = round(al_d8$item.stats$sd, 3),
  r_item_total_corregida = round(al_d8$item.stats$r.drop, 3),
  Alpha_si_se_elimina = round(al_d8$alpha.drop$raw_alpha, 3)
)
write.csv(tab_it_rel, file.path(DIR_TABLAS, "T12_item_total_EROS8.csv"), row.names = FALSE)

# 2. Test-Retest sobre Registro Quincenal vigente (Nov 30, 2026) usando EROS-8 (na.rm = FALSE)
reg <- df_reg_raw
for (p in ITEMS_EROS10) reg[[p]] <- suppressWarnings(as.numeric(reg[[p]]))
reg$EROS8_Total <- rowSums(reg[, ITEMS_EROS8], na.rm = FALSE)
reg$EROS8_F1    <- rowSums(reg[, f1], na.rm = FALSE)
reg$EROS8_F2    <- rowSums(reg[, f2], na.rm = FALSE)
reg$Fecha_dt    <- as.Date(suppressWarnings(as.numeric(reg$Fecha)), origin = "1899-12-30")

# T1 vs T3
t1_df <- reg[reg$Tiempo == "T1", c("ID", "Sexo", "Edad", "Estado", "Fecha_dt", "EROS8_Total", "EROS8_F1", "EROS8_F2")]
t3_df <- reg[reg$Tiempo == "T3", c("ID", "Fecha_dt", "EROS8_Total", "EROS8_F1", "EROS8_F2")]
tr <- merge(t1_df, t3_df, by = "ID", suffixes = c("_T1", "_T3"))
tr <- tr[complete.cases(tr[, c("EROS8_Total_T1", "EROS8_Total_T3")]), ]
tr$Intervalo_dias <- as.numeric(tr$Fecha_dt_T3 - tr$Fecha_dt_T1)

calc_tr <- function(x, y, nombre) {
  n <- length(x)
  # psych::ICC calcula ICC(2,1) como ICC2 (two-way random, single raters, absolute agreement)
  icc_obj <- psych::ICC(cbind(x, y))$results
  icc2 <- icc_obj[icc_obj$type == "ICC2", ]
  sd_x <- sd(x)
  diff <- y - x
  sd_diff <- sd(diff)
  eem_icc <- sd_x * sqrt(1 - icc2$ICC)
  eem_diff <- sd_diff / sqrt(2)
  mdc_95 <- 1.96 * sqrt(2) * eem_icc
  tt <- t.test(y, x, paired = TRUE)
  d_coh <- mean(diff) / sd_x
  data.frame(
    Medida = nombre,
    N = n,
    Media_T1 = round(mean(x), 2), DE_T1 = round(sd(x), 2),
    Media_T3 = round(mean(y), 2), DE_T3 = round(sd(y), 2),
    Pearson_r = round(cor(x, y, method = "pearson"), 3),
    Spearman_rho = round(cor(x, y, method = "spearman"), 3),
    ICC_tipo = "ICC(2,1) acuerdo absoluto",
    ICC = round(icc2$ICC, 3),
    ICC_IC95 = sprintf("[%.3f, %.3f]", icc2$`lower bound`, icc2$`upper bound`),
    Dif_media_T3_T1 = round(mean(diff), 2),
    DE_dif = round(sd_diff, 2),
    BlandAltman_LoA_95 = sprintf("[%.2f, %.2f]", mean(diff) - 1.96 * sd_diff, mean(diff) + 1.96 * sd_diff),
    EEM_ICC = round(eem_icc, 2),
    EEM_diff = round(eem_diff, 2),
    MDC_95 = round(mdc_95, 2),
    t_pareada = round(unname(tt$statistic), 3),
    p_pareada = round(tt$p.value, 4),
    d_Cohen = round(d_coh, 3)
  )
}

tab_tr <- rbind(
  calc_tr(tr$EROS8_Total_T1, tr$EROS8_Total_T3, "EROS-8 Total"),
  calc_tr(tr$EROS8_F1_T1,    tr$EROS8_F1_T3,    "EROS-8 Factor 1 (Social)"),
  calc_tr(tr$EROS8_F2_T1,    tr$EROS8_F2_T3,    "EROS-8 Factor 2 (Negativo)")
)
write.csv(tab_tr, file.path(DIR_TABLAS, "T13_test_retest_EROS8.csv"), row.names = FALSE)

# Resumen de intervalos temporales
int_res <- data.frame(
  N = nrow(tr),
  Intervalo_min_dias = min(tr$Intervalo_dias, na.rm = TRUE),
  Intervalo_Q1_dias  = quantile(tr$Intervalo_dias, 0.25, na.rm = TRUE),
  Intervalo_mediana_dias = median(tr$Intervalo_dias, na.rm = TRUE),
  Intervalo_media_dias   = round(mean(tr$Intervalo_dias, na.rm = TRUE), 1),
  Intervalo_Q3_dias  = quantile(tr$Intervalo_dias, 0.75, na.rm = TRUE),
  Intervalo_max_dias = max(tr$Intervalo_dias, na.rm = TRUE),
  N_Hombres = sum(tr$Sexo == "Masculino", na.rm = TRUE)
)
write.csv(int_res, file.path(DIR_TABLAS, "T14_intervalos_test_retest.csv"), row.names = FALSE)

# Bland-Altman PNG para EROS-8 Total
tr$Media_Tot <- (tr$EROS8_Total_T1 + tr$EROS8_Total_T3) / 2
tr$Dif_Tot   <- tr$EROS8_Total_T3 - tr$EROS8_Total_T1
md <- mean(tr$Dif_Tot); sdd <- sd(tr$Dif_Tot)
p_ba <- ggplot(tr, aes(x = Media_Tot, y = Dif_Tot)) +
  geom_point(alpha = 0.7, color = "#1b4f72", size = 2.5) +
  geom_hline(yintercept = md, color = "#c0392b", linetype = "dashed", linewidth = 0.9) +
  geom_hline(yintercept = md + 1.96 * sdd, color = "#7b241c", linetype = "dotted", linewidth = 0.8) +
  geom_hline(yintercept = md - 1.96 * sdd, color = "#7b241c", linetype = "dotted", linewidth = 0.8) +
  labs(
    title = "Bland-Altman: EROS-8 Total (T1 vs T3, Registro Nov 2026)",
    subtitle = sprintf("n = %d hombres | ICC(2,1) = %.3f | Diferencia media = %.2f | LoA 95%% [%.2f, %.2f]",
                       nrow(tr), tab_tr$ICC[1], md, md - 1.96 * sdd, md + 1.96 * sdd),
    x = "Media (T1 + T3) / 2", y = "Diferencia (T3 - T1)"
  ) +
  theme_minimal(base_size = 11)
ggsave(file.path(DIR_TABLAS, "F02_bland_altman_EROS8.png"), p_ba, width = 7, height = 4.5, dpi = 300)

print(tab_rel)
print(tab_tr[, c("Medida", "N", "Media_T1", "Media_T3", "ICC", "ICC_IC95", "EEM_ICC", "MDC_95", "BlandAltman_LoA_95")])
