# 01_afc_y_ceros_f3.R — Auditoría de ceros, revisión técnica del AFC (WLSMV, ULSMV, MLR) y sensibilidad
source(file.path("G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_3_CIERRE_VALIDACION/scripts", "00_datos_f3.R"))
suppressPackageStartupMessages({ library(psych); library(lavaan) })
set.seed(2026)

# 1. Detalle exacto de los 8 participantes con algún cero en P1..P10
idx_z <- which(df_f3$n_ceros_E10 > 0)
tab_ceros <- df_f3[idx_z, c("ID", "Sexo", "Edad", "Sustancia", paste0("EROS_", ITEMS_EROS10), "n_ceros_E10", "n_ceros_E8", "BADS_Activacion", "BADS_Evitacion")]
write.csv(tab_ceros, file.path(DIR_F3, "T_F3_01_detalle_8_casos_con_ceros.csv"), row.names = FALSE)

# 2. Preparación de 3 conjuntos para sensibilidad del AFC 2F:
#   A) N = 289 tal cual (0..4)
#   B) N = 288 sin ID 88 (todo ceros), manteniendo ceros aislados como 0
#   C) N = 285 casos completos en escala estricta 1..4 (excluyendo los 4 casos con ceros en EROS-8: IDs 21, 77, 88, 229)
#   D) N = 288 sin ID 88, recodificando los 4 ceros aislados en EROS-8 a NA (pairwise WLSMV)
d8_289 <- df_f3[, e8_cols]; names(d8_289) <- sub("^EROS_", "", names(d8_289))
d8_288 <- d8_289[!df_f3$todo_cero, , drop = FALSE]
d8_285 <- d8_289[df_f3$n_ceros_E8 == 0, , drop = FALSE]
d8_288_na <- d8_288; d8_288_na[d8_288_na == 0] <- NA

m_1f <- "EROS =~ P1 + P2 + P3 + P4 + P5 + P8 + P9 + P10"
m_2f <- "F1_Social =~ P1 + P3 + P4 + P8 + P10\nF2_Negativo =~ P2 + P5 + P9\nF1_Social ~~ F2_Negativo"

fit_metrics_row <- function(fit, nombre, est_name) {
  post <- tryCatch(lavInspect(fit, "post.check"), error = function(e) FALSE)
  s <- fitMeasures(fit, c("chisq", "df", "pvalue", "cfi", "tli", "rmsea", "rmsea.ci.lower", "rmsea.ci.upper", "srmr",
                          "chisq.scaled", "df.scaled", "pvalue.scaled", "cfi.scaled", "tli.scaled", "rmsea.scaled", "rmsea.ci.lower.scaled", "rmsea.ci.upper.scaled",
                          "cfi.robust", "tli.robust", "rmsea.robust", "rmsea.ci.lower.robust", "rmsea.ci.upper.robust"))
  data.frame(
    Modelo = nombre, Estimador = est_name, N = lavInspect(fit, "nobs"), PostCheck = isTRUE(post),
    chisq_std = round(s["chisq"], 2), df = s["df"],
    CFI_std = round(s["cfi"], 3), TLI_std = round(s["tli"], 3), RMSEA_std = round(s["rmsea"], 3),
    chisq_scaled = round(s["chisq.scaled"], 2), p_scaled = signif(s["pvalue.scaled"], 3),
    CFI_scaled = round(s["cfi.scaled"], 3), TLI_scaled = round(s["tli.scaled"], 3),
    RMSEA_scaled = round(s["rmsea.scaled"], 3), RMSEA_CI90_scaled = sprintf("[%.3f, %.3f]", s["rmsea.ci.lower.scaled"], s["rmsea.ci.upper.scaled"]),
    CFI_robust = round(s["cfi.robust"], 3), TLI_robust = round(s["tli.robust"], 3),
    RMSEA_robust = round(s["rmsea.robust"], 3), RMSEA_CI90_robust = sprintf("[%.3f, %.3f]", s["rmsea.ci.lower.robust"], s["rmsea.ci.upper.robust"]),
    SRMR = round(s["srmr"], 3),
    row.names = NULL
  )
}

f_1f_289 <- cfa(m_1f, data = d8_289, ordered = names(d8_289), estimator = "WLSMV", std.lv = TRUE)
f_2f_289 <- cfa(m_2f, data = d8_289, ordered = names(d8_289), estimator = "WLSMV", std.lv = TRUE)
f_2f_288 <- cfa(m_2f, data = d8_288, ordered = names(d8_288), estimator = "WLSMV", std.lv = TRUE)
f_2f_285 <- cfa(m_2f, data = d8_285, ordered = names(d8_285), estimator = "WLSMV", std.lv = TRUE)
f_2f_288na <- cfa(m_2f, data = d8_288_na, ordered = names(d8_288_na), estimator = "WLSMV", missing = "pairwise", std.lv = TRUE)
f_2f_ulsmv <- cfa(m_2f, data = d8_285, ordered = names(d8_285), estimator = "ULSMV", std.lv = TRUE)
f_2f_mlr   <- cfa(m_2f, data = d8_285, estimator = "MLR", std.lv = TRUE)

tab_afc_f3 <- rbind(
  fit_metrics_row(f_1f_289,   "1F (N=289, 0-4)",             "WLSMV"),
  fit_metrics_row(f_2f_289,   "2F (N=289, 0-4)",             "WLSMV"),
  fit_metrics_row(f_2f_288,   "2F sin ID 88 (N=288)",        "WLSMV"),
  fit_metrics_row(f_2f_285,   "2F estricto 1-4 (N=285)",     "WLSMV"),
  fit_metrics_row(f_2f_288na, "2F sin ID88 + 0->NA (N=288)", "WLSMV"),
  fit_metrics_row(f_2f_ulsmv, "2F estricto 1-4 (N=285)",     "ULSMV"),
  fit_metrics_row(f_2f_mlr,   "2F estricto 1-4 (N=285)",     "MLR")
)
write.csv(tab_afc_f3, file.path(DIR_F3, "T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv"), row.names = FALSE)

# Comparación Satorra-Bentler 1F vs 2F tanto en N=289 como en N=285
f_1f_285 <- cfa(m_1f, data = d8_285, ordered = names(d8_285), estimator = "WLSMV", std.lv = TRUE)
lrt_289 <- lavTestLRT(f_1f_289, f_2f_289)
lrt_285 <- lavTestLRT(f_1f_285, f_2f_285)
tab_lrt <- data.frame(
  Muestra = c("N=289 (base 0-4)", "N=285 (estricto 1-4)"),
  Delta_Chisq_Satorra2000 = round(c(lrt_289$`Chisq diff`[2], lrt_285$`Chisq diff`[2]), 3),
  df_diff = c(lrt_289$`Df diff`[2], lrt_285$`Df diff`[2]),
  p_valor = signif(c(lrt_289$`Pr(>Chisq)`[2], lrt_285$`Pr(>Chisq)`[2]), 4)
)
write.csv(tab_lrt, file.path(DIR_F3, "T_F3_03_comparacion_1F_vs_2F_WLSMV.csv"), row.names = FALSE)

# Parámetros completos del modelo 2F (umbrales, cargas, covarianza) en N=289 y N=285
par_289 <- parameterEstimates(f_2f_289, standardized = TRUE)
par_289_clean <- par_289[par_289$op %in% c("=~", "|", "~~"), c("lhs", "op", "rhs", "est", "se", "pvalue", "std.all")]
write.csv(par_289_clean, file.path(DIR_F3, "T_F3_04_parametros_completos_AFC_2F_N289.csv"), row.names = FALSE)

par_285 <- parameterEstimates(f_2f_285, standardized = TRUE)
par_285_clean <- par_285[par_285$op %in% c("=~", "|", "~~"), c("lhs", "op", "rhs", "est", "se", "pvalue", "std.all")]
write.csv(par_285_clean, file.path(DIR_F3, "T_F3_05_parametros_completos_AFC_2F_N285.csv"), row.names = FALSE)

# Índices de modificación (diagnóstico de dependencias locales, sin modificar el modelo)
mi_289 <- modificationIndices(f_2f_289, sort. = TRUE, minimum.value = 5)
mi_289 <- mi_289[mi_289$op == "~~", c("lhs", "op", "rhs", "mi", "epc", "sepc.all")]
write.csv(head(mi_289, 10), file.path(DIR_F3, "T_F3_06_diagnostico_residuos_MI_N289.csv"), row.names = FALSE)

print(tab_afc_f3[, c("Modelo", "Estimador", "N", "CFI_scaled", "RMSEA_scaled", "RMSEA_CI90_scaled", "CFI_robust", "RMSEA_robust", "SRMR")])
print(tab_lrt)
print(head(mi_289, 6))
