# 03_fiab_retest_bads_f3.R — Fiabilidad (sensibilidad ceros), Test-Retest (sensibilidad intervalo temporal) y BADS consolidado
if (!exists("df_f3")) source(if (file.exists("scripts/R/fase3/00_datos_f3.R")) "scripts/R/fase3/00_datos_f3.R" else "00_datos_f3.R")
suppressPackageStartupMessages({ library(psych); library(boot); library(ggplot2); library(openxlsx) })
set.seed(2026)

f1 <- c("P1", "P3", "P4", "P8", "P10")
f2 <- c("P2", "P5", "P9")

# 1. Fiabilidad N=289 vs N=285 (estricto 1-4)
boot_alpha <- function(dat, idx) { S <- cov(dat[idx, , drop = FALSE]); k <- ncol(S); (k / (k - 1)) * (1 - sum(diag(S)) / sum(S)) }
boot_omega1 <- function(dat, idx) {
  f <- tryCatch(suppressWarnings(fa(dat[idx, , drop = FALSE], nfactors = 1, fm = "ml", rotate = "none")), error = function(e) NULL)
  if (is.null(f)) return(NA)
  l <- as.numeric(f$loadings[, 1]); u <- as.numeric(f$uniquenesses); sum(l)^2 / (sum(l)^2 + sum(u))
}
ci_boot <- function(dat, fn, B = 1000) { b <- boot(dat, fn, R = B); ci <- tryCatch(boot.ci(b, type = "perc")$percent[4:5], error = function(e) c(NA, NA)); c(est = b$t0, lwr = ci[1], upr = ci[2]) }

calc_rel_set <- function(d_sub, etiqueta) {
  do.call(rbind, lapply(list(list(d_sub, "EROS-8 Total"), list(d_sub[, f1], "Factor 1 (Social)"), list(d_sub[, f2], "Factor 2 (Negativo)")), function(x) {
    dat <- x[[1]]; nm <- x[[2]]
    ac <- ci_boot(dat, boot_alpha, 1000)
    om_p <- suppressWarnings(psych::omega(polychoric(dat)$rho, nfactors = 1, plot = FALSE)$omega.tot)
    om_ml <- ci_boot(dat, boot_omega1, 400)
    data.frame(
      Muestra = etiqueta, Escala = nm, N = nrow(dat),
      Alpha = round(unname(ac["est"]), 3), Alpha_IC95 = sprintf("[%.3f, %.3f]", ac["lwr"], ac["upr"]),
      Omega_Poly_1F = round(om_p, 3), Omega_ML_1F = round(unname(om_ml["est"]), 3),
      Omega_ML_IC95 = sprintf("[%.3f, %.3f]", om_ml["lwr"], om_ml["upr"])
    )
  }))
}

d8_289 <- df_f3[, e8_cols]; names(d8_289) <- sub("^EROS_", "", names(d8_289))
d8_285 <- d8_289[df_f3$n_ceros_E8 == 0, , drop = FALSE]
tab_rel_f3 <- rbind(calc_rel_set(d8_289, "Base completa (N=289)"), calc_rel_set(d8_285, "Estricto 1-4 sin ceros (N=285)"))
write.csv(tab_rel_f3, file.path(DIR_F3, "T_F3_10_fiabilidad_sensibilidad_ceros.csv"), row.names = FALSE)

# 2. Test-Retest con sensibilidad por intervalo temporal (Registro Nov 30, 2026)
reg <- df_reg_raw
for (p in ITEMS_EROS10) reg[[p]] <- suppressWarnings(as.numeric(reg[[p]]))
reg$EROS8_Total <- rowSums(reg[, ITEMS_EROS8], na.rm = FALSE)
reg$EROS8_F1    <- rowSums(reg[, f1], na.rm = FALSE)
reg$EROS8_F2    <- rowSums(reg[, f2], na.rm = FALSE)
reg$Fecha_dt    <- as.Date(suppressWarnings(as.numeric(reg$Fecha)), origin = "1899-12-30")

t1 <- reg[reg$Tiempo == "T1", c("ID", "Sexo", "Edad", "Estado", "Fecha_dt", "EROS8_Total", "EROS8_F1", "EROS8_F2")]
t3 <- reg[reg$Tiempo == "T3", c("ID", "Fecha_dt", "EROS8_Total", "EROS8_F1", "EROS8_F2")]
tr <- merge(t1, t3, by = "ID", suffixes = c("_T1", "_T3"))
tr <- tr[complete.cases(tr[, c("EROS8_Total_T1", "EROS8_Total_T3")]), ]
tr$Intervalo_dias <- as.numeric(tr$Fecha_dt_T3 - tr$Fecha_dt_T1)
tr$Abs_dif <- abs(tr$EROS8_Total_T3 - tr$EROS8_Total_T1)

eval_tr_sub <- function(sub_df, col1, col2, etiqueta, medida) {
  x <- sub_df[[col1]]; y <- sub_df[[col2]]
  icc2 <- psych::ICC(cbind(x, y))$results
  r2 <- icc2[icc2$type == "ICC2", ]
  sd_x <- sd(x); diff <- y - x; sdd <- sd(diff)
  eem <- sd_x * sqrt(1 - r2$ICC); mdc <- 1.96 * sqrt(2) * eem
  tt <- t.test(y, x, paired = TRUE)
  data.frame(
    Submuestra = etiqueta, Medida = medida, N = nrow(sub_df),
    Rango_dias = sprintf("%d-%d (med=%g)", min(sub_df$Intervalo_dias, na.rm=TRUE), max(sub_df$Intervalo_dias, na.rm=TRUE), median(sub_df$Intervalo_dias, na.rm=TRUE)),
    M_T1 = round(mean(x), 2), M_T3 = round(mean(y), 2),
    Pearson_r = round(cor(x, y), 3),
    ICC_2_1 = round(r2$ICC, 3), ICC_IC95 = sprintf("[%.3f, %.3f]", r2$`lower bound`, r2$`upper bound`),
    Dif_media = round(mean(diff), 2), p_pareada = round(tt$p.value, 4), d_Cohen = round(mean(diff)/sd_x, 3),
    EEM = round(eem, 2), MDC_95 = round(mdc, 2), LoA_95 = sprintf("[%.2f, %.2f]", mean(diff)-1.96*sdd, mean(diff)+1.96*sdd)
  )
}

tr_21_35 <- tr[!is.na(tr$Intervalo_dias) & tr$Intervalo_dias >= 21 & tr$Intervalo_dias <= 35, ]
tr_14_45 <- tr[!is.na(tr$Intervalo_dias) & tr$Intervalo_dias >= 14 & tr$Intervalo_dias <= 45, ]

tab_tr_sens <- rbind(
  eval_tr_sub(tr,       "EROS8_Total_T1", "EROS8_Total_T3", "Completa (7-377 d)",              "EROS-8 Total"),
  eval_tr_sub(tr,       "EROS8_F1_T1",    "EROS8_F1_T3",    "Completa (7-377 d)",              "EROS-8 F1"),
  eval_tr_sub(tr,       "EROS8_F2_T1",    "EROS8_F2_T3",    "Completa (7-377 d)",              "EROS-8 F2"),
  eval_tr_sub(tr_21_35, "EROS8_Total_T1", "EROS8_Total_T3", "Ventana estándar (21-35 días)",   "EROS-8 Total"),
  eval_tr_sub(tr_21_35, "EROS8_F1_T1",    "EROS8_F1_T3",    "Ventana estándar (21-35 días)",   "EROS-8 F1"),
  eval_tr_sub(tr_21_35, "EROS8_F2_T1",    "EROS8_F2_T3",    "Ventana estándar (21-35 días)",   "EROS-8 F2"),
  eval_tr_sub(tr_14_45, "EROS8_Total_T1", "EROS8_Total_T3", "Ventana ampliada (14-45 días)",   "EROS-8 Total")
)
write.csv(tab_tr_sens, file.path(DIR_F3, "T_F3_11_test_retest_sensibilidad_intervalo.csv"), row.names = FALSE)

cor_int <- cor.test(tr$Intervalo_dias, tr$Abs_dif, method = "spearman")
write.csv(data.frame(N = nrow(tr), Spearman_rho_intervalo_vs_abs_dif = round(unname(cor_int$estimate), 3), p = round(cor_int$p.value, 4)),
          file.path(DIR_F3, "T_F3_12_correlacion_intervalo_cambio.csv"), row.names = FALSE)

# 3. Sensibilidad BADS-EROS en N=284 (excluyendo los 4 casos con cero en EROS-8 y el ID 258 con NA en BADS)
df_284 <- df_f3[df_f3$n_ceros_E8 == 0 & !is.na(df_f3$BADS_Evitacion), ]
b_vars <- c("BADS_Activacion", "BADS_Evitacion", "BADS_Trabajo", "BADS_Social", "BADS_Total_Kanter")
e_vars <- c("EROS8_Total", "EROS8_F1", "EROS8_F2")
tab_bads_284 <- do.call(rbind, lapply(e_vars, function(ev) {
  do.call(rbind, lapply(b_vars, function(bv) {
    ct <- cor.test(df_284[[ev]], df_284[[bv]], method = "pearson")
    cs <- suppressWarnings(cor.test(df_284[[ev]], df_284[[bv]], method = "spearman"))
    data.frame(EROS = ev, BADS = bv, N = nrow(df_284),
               r = round(unname(ct$estimate), 3), IC95 = sprintf("[%.3f, %.3f]", ct$conf.int[1], ct$conf.int[2]),
               p = ct$p.value, rho = round(unname(cs$estimate), 3))
  }))
}))
tab_bads_284$p_FDR <- round(p.adjust(tab_bads_284$p, method = "BH"), 4)
tab_bads_284$p <- signif(tab_bads_284$p, 4)
write.csv(tab_bads_284, file.path(DIR_F3, "T_F3_13_correlaciones_BADS_estricto_N284.csv"), row.names = FALSE)

# 4. Consolidar resultados finales en 08_RESULTADOS_FINALES.csv y 07_TABLAS_FINALES.xlsx
f2_tab <- if (dir.exists(DIR_F2_TABLAS) && length(list.files(DIR_F2_TABLAS, pattern = "^T01_")) > 0) DIR_F2_TABLAS else file.path(REPO_ROOT, "outputs", "baseline", "fase2_tables")
wb <- createWorkbook()
all_csvs <- c(
  sort(list.files(DIR_F3, pattern = "^T_F3_.*\\.csv$", full.names = TRUE)),
  file.path(f2_tab, c("T01_distribucion_items_EROS10.csv", "T04_adecuacion_y_autovalores_EROS8.csv",
                      "T05_comparacion_AFE_EROS8.csv", "T06_cargas_AFE_2F_EROS8.csv",
                      "T10_residuos_correlacion_AFC_2F_EROS8.csv", "T15_comparacion_57_sin_Activacion_Excel.csv",
                      "T17_correlaciones_EROS8_BADS.csv"))
)
for (f in all_csvs) {
  if (file.exists(f)) {
    sh <- substr(sub("^T_", "", sub("\\.csv$", "", basename(f))), 1, 31)
    addWorksheet(wb, sh)
    writeData(wb, sh, read.csv(f, check.names = FALSE))
  }
}
saveWorkbook(wb, file.path(DIR_F3, "07_TABLAS_FINALES.xlsx"), overwrite = TRUE)

# Resumen maestro 08_RESULTADOS_FINALES.csv (calculado dinámicamente desde tablas generadas, sin valores duros)
tab_afc_f3  <- read.csv(file.path(DIR_F3, "T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv"))
tab_lrt     <- read.csv(file.path(DIR_F3, "T_F3_03_comparacion_1F_vs_2F_WLSMV.csv"))
tab_afe     <- read.csv(file.path(f2_tab, "T04_adecuacion_y_autovalores_EROS8.csv"))
tab_bads_f2 <- read.csv(file.path(f2_tab, "T17_correlaciones_EROS8_BADS.csv"))
o2f_tot     <- round(suppressWarnings(psych::omega(polychoric(d8_289)$rho, nfactors = 2, plot = FALSE)$omega.tot), 3)
r_afc2      <- tab_afc_f3[tab_afc_f3$Modelo == "2F (N=289, 0-4)", ]
r_afc2_14   <- tab_afc_f3[tab_afc_f3$Modelo == "2F estricto 1-4 (N=285)" & tab_afc_f3$Estimador == "WLSMV", ]
b_act <- tab_bads_f2[tab_bads_f2$Bloque == "BADS_Reconstruido_N288_289" & tab_bads_f2$EROS == "EROS8_F1" & tab_bads_f2$BADS == "BADS_Activacion_Rec", ]
b_evi <- tab_bads_f2[tab_bads_f2$Bloque == "BADS_Reconstruido_N288_289" & tab_bads_f2$EROS == "EROS8_F2" & tab_bads_f2$BADS == "BADS_Evitacion_Rec", ]
b_soc <- tab_bads_f2[tab_bads_f2$Bloque == "BADS_Reconstruido_N288_289" & tab_bads_f2$EROS == "EROS8_F2" & tab_bads_f2$BADS == "BADS_Social_Rec", ]

res_maestro <- data.frame(
  Dominio = c("Estructura_AFE", "Estructura_AFC_2F", "Estructura_AFC_2F_estricto1a4", "Estructura_AFC_vs_1F",
              "Fiabilidad_Total", "Fiabilidad_F1", "Fiabilidad_F2",
              "TestRetest_Total_Completa", "TestRetest_Total_21_35d",
              "Validez_F1_Activacion_N288", "Validez_F2_Evitacion_N288", "Validez_F2_Social_N288"),
  N = c(289, r_afc2$N, r_afc2_14$N, 289, 289, 289, 289, tab_tr_sens$N[1], tab_tr_sens$N[4],
        b_act$N_efectivo, b_evi$N_efectivo, b_soc$N_efectivo),
  Indicador = c("KMO / Bartlett p", "CFI.s / TLI.s / RMSEA.s [IC] / SRMR", "CFI.s / TLI.s / RMSEA.s [IC] / SRMR", "Delta chi2 Satorra-2000",
                "Alpha [IC] / Omega_2F", "Alpha [IC] / Omega_poly", "Alpha [IC] / Omega_poly",
                "ICC(2,1) [IC] / EEM / MDC95", "ICC(2,1) [IC] / EEM / MDC95",
                "r Pearson [IC] / p_FDR", "r Pearson [IC] / p_FDR", "r Pearson [IC] / p_FDR"),
  Valor = c(
    paste0(tab_afe$KMO_general[1], " / ", tab_afe$Bartlett_p[1]),
    paste0(r_afc2$CFI_scaled, " / ", r_afc2$TLI_scaled, " / ", r_afc2$RMSEA_scaled, " ", r_afc2$RMSEA_CI90_scaled, " / ", r_afc2$SRMR),
    paste0(r_afc2_14$CFI_scaled, " / ", r_afc2_14$TLI_scaled, " / ", r_afc2_14$RMSEA_scaled, " ", r_afc2_14$RMSEA_CI90_scaled, " / ", r_afc2_14$SRMR),
    paste0(tab_lrt$Delta_Chisq_Satorra2000[1], " (gl=", tab_lrt$df_diff[1], ", p=", tab_lrt$p_valor[1], ")"),
    paste0(tab_rel_f3$Alpha[1], " ", tab_rel_f3$Alpha_IC95[1], " / ", o2f_tot),
    paste0(tab_rel_f3$Alpha[2], " ", tab_rel_f3$Alpha_IC95[2], " / ", tab_rel_f3$Omega_Poly_1F[2]),
    paste0(tab_rel_f3$Alpha[3], " ", tab_rel_f3$Alpha_IC95[3], " / ", tab_rel_f3$Omega_Poly_1F[3]),
    paste0(tab_tr_sens$ICC_2_1[1], " ", tab_tr_sens$ICC_IC95[1], " / ", tab_tr_sens$EEM[1], " / ", tab_tr_sens$MDC_95[1]),
    paste0(tab_tr_sens$ICC_2_1[4], " ", tab_tr_sens$ICC_IC95[4], " / ", tab_tr_sens$EEM[4], " / ", tab_tr_sens$MDC_95[4]),
    paste0(b_act$Pearson_r, " ", b_act$Pearson_IC95, " / ", b_act$p_Pearson_FDR),
    paste0(b_evi$Pearson_r, " ", b_evi$Pearson_IC95, " / ", b_evi$p_Pearson_FDR),
    paste0(b_soc$Pearson_r, " ", b_soc$Pearson_IC95, " / ", b_soc$p_Pearson_FDR)
  )
)
write.csv(res_maestro, file.path(DIR_F3, "08_RESULTADOS_FINALES.csv"), row.names = FALSE)

print(tab_rel_f3)
print(tab_tr_sens[, c("Submuestra", "Medida", "N", "Rango_dias", "ICC_2_1", "ICC_IC95", "Dif_media", "p_pareada", "EEM", "MDC_95")])
print(tab_bads_284)
