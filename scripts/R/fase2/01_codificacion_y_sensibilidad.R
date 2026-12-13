# 01_codificacion_y_sensibilidad.R — Sensibilidad a ceros (0 vs NA) e inversión de F2 (5 - X)
source(file.path("G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES", "00_config_y_datos.R"))
suppressPackageStartupMessages({ library(psych); library(lavaan) })
set.seed(2026)

# 1. Auditoría de frecuencias de respuesta por ítem (P1..P10)
freq_list <- lapply(ITEMS_EROS10, function(it) {
  v <- df_eros_raw[[it]]
  data.frame(
    Item = it,
    N = length(v),
    N_0 = sum(v == 0, na.rm = TRUE),
    N_1 = sum(v == 1, na.rm = TRUE),
    N_2 = sum(v == 2, na.rm = TRUE),
    N_3 = sum(v == 3, na.rm = TRUE),
    N_4 = sum(v == 4, na.rm = TRUE),
    Pct_Techo_4 = round(100 * mean(v == 4, na.rm = TRUE), 1),
    Pct_Suelo_0o1 = round(100 * mean(v <= 1, na.rm = TRUE), 1),
    Media = round(mean(v, na.rm = TRUE), 3),
    DE = round(sd(v, na.rm = TRUE), 3)
  )
})
tab_items <- do.call(rbind, freq_list)
write.csv(tab_items, file.path(DIR_TABLAS, "T01_distribucion_items_EROS10.csv"), row.names = FALSE)

# 2. Análisis de sensibilidad de codificación (4 escenarios plausibles sobre EROS-8)
eval_escenario <- function(df_mat, df_ref, nombre) {
  n_comp <- sum(complete.cases(df_mat))
  d_c <- df_mat[complete.cases(df_mat), , drop = FALSE]
  names(d_c) <- sub("^EROS_", "", names(d_c))
  f1 <- c("P1", "P3", "P4", "P8", "P10")
  f2 <- c("P2", "P5", "P9")
  al_tot <- psych::alpha(d_c, check.keys = FALSE)$total$raw_alpha
  al_f1  <- psych::alpha(d_c[, f1], check.keys = FALSE)$total$raw_alpha
  al_f2  <- psych::alpha(d_c[, f2], check.keys = FALSE)$total$raw_alpha
  m2 <- "F1 =~ P1+P3+P4+P8+P10\nF2 =~ P2+P5+P9"
  fit <- tryCatch(cfa(m2, data = d_c, ordered = names(d_c), estimator = "WLSMV", std.lv = TRUE), error = function(e) NULL)
  if (!is.null(fit)) {
    fm <- fitMeasures(fit, c("cfi.scaled", "tli.scaled", "rmsea.scaled", "srmr"))
    r_f1f2 <- inspect(fit, "std")$psi["F1", "F2"]
  } else {
    fm <- c(cfi.scaled = NA, tli.scaled = NA, rmsea.scaled = NA, srmr = NA)
    r_f1f2 <- NA
  }
  idx_ok <- complete.cases(df_mat) & !is.na(df_ref$BADS_Activacion_Rec) & !is.na(df_ref$BADS_Evitacion_Rec)
  tot_v <- rowSums(df_mat[idx_ok, , drop = FALSE])
  f2_v  <- rowSums(df_mat[idx_ok, paste0("EROS_", f2), drop = FALSE])
  data.frame(
    Escenario = nombre,
    N_completo = n_comp,
    Media_Total = round(mean(rowSums(d_c)), 2),
    DE_Total = round(sd(rowSums(d_c)), 2),
    Alpha_Total = round(al_tot, 3),
    Alpha_F1 = round(al_f1, 3),
    Alpha_F2 = round(al_f2, 3),
    CFI_scaled = round(unname(fm["cfi.scaled"]), 3),
    RMSEA_scaled = round(unname(fm["rmsea.scaled"]), 3),
    SRMR = round(unname(fm["srmr"]), 3),
    r_F1_F2_CFA = round(r_f1f2, 3),
    r_Tot_Activacion = round(cor(tot_v, df_ref$BADS_Activacion_Rec[idx_ok]), 3),
    r_F2_Activacion  = round(cor(f2_v,  df_ref$BADS_Activacion_Rec[idx_ok]), 3),
    r_F2_Evitacion   = round(cor(f2_v,  df_ref$BADS_Evitacion_Rec[idx_ok]), 3)
  )
}

mat_as_is   <- df_analitica[, e8_cols]
mask_no88   <- !df_analitica$EROS_all_zero
mat_no_id88 <- df_analitica[mask_no88, e8_cols]
mat_zero_na <- df_e8_zero_na
mat_inv_f2  <- df_e8_inv

tab_sens <- rbind(
  eval_escenario(mat_as_is,   df_analitica,             "1. Base tal cual (N=289, 0 incluido, sin invertir F2)"),
  eval_escenario(mat_no_id88, df_analitica[mask_no88,], "2. Excluyendo ID 88 todo-ceros (N=288, sin invertir F2)"),
  eval_escenario(mat_zero_na, df_analitica,             "3. Ceros como NA -> casos completos (N=285, sin invertir F2)"),
  eval_escenario(mat_inv_f2,  df_analitica,             "4. Ceros como NA + F2 invertida 5-X (N=285)")
)
write.csv(tab_sens, file.path(DIR_TABLAS, "T02_sensibilidad_codificacion_EROS8.csv"), row.names = FALSE)
print(tab_sens)
