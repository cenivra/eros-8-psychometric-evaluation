# 02_analisis_factorial.R — AFE, AFC (WLSMV: convencional, escalado y robusto) y ESEM para EROS-8
source(file.path("G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES", "00_config_y_datos.R"))
suppressPackageStartupMessages({ library(psych); library(lavaan); library(ggplot2) })
set.seed(2026)

# Datos EROS-8 (base principal N=289 y sensibilidad N=285 sin ceros)
d8 <- df_analitica[, e8_cols]
names(d8) <- sub("^EROS_", "", names(d8)) # P1, P2, P3, P4, P5, P8, P9, P10

# 1. Matriz policórica y adecuación muestral
poly_res <- polychoric(d8)
R_poly <- poly_res$rho
write.csv(round(R_poly, 4), file.path(DIR_TABLAS, "T03_matriz_policorica_EROS8.csv"))

kmo_res  <- KMO(R_poly)
bart_res <- cortest.bartlett(R_poly, n = nrow(d8))
ev       <- eigen(R_poly)$values
ap_res   <- fa.parallel(R_poly, n.obs = nrow(d8), fm = "ml", fa = "fa", n.iter = 200, plot = FALSE)

adequacy <- data.frame(
  KMO_general = round(kmo_res$MSA, 3),
  Bartlett_chi2 = round(bart_res$chisq, 2),
  Bartlett_df = bart_res$df,
  Bartlett_p = signif(bart_res$p.value, 4),
  Autovalor_1 = round(ev[1], 3),
  Autovalor_2 = round(ev[2], 3),
  Autovalor_3 = round(ev[3], 3),
  Factores_AP = ap_res$nfact
)
write.csv(adequacy, file.path(DIR_TABLAS, "T04_adecuacion_y_autovalores_EROS8.csv"), row.names = FALSE)

# 2. AFE (1, 2 y 3 factores, ML + oblimin sobre policórica)
efa1 <- fa(R_poly, nfactors = 1, fm = "ml", rotate = "oblimin", n.obs = nrow(d8))
efa2 <- fa(R_poly, nfactors = 2, fm = "ml", rotate = "oblimin", n.obs = nrow(d8))
efa3 <- fa(R_poly, nfactors = 3, fm = "ml", rotate = "oblimin", n.obs = nrow(d8))

tab_afe_comp <- data.frame(
  Modelo = c("AFE 1 factor", "AFE 2 factores", "AFE 3 factores"),
  Var_Explicada = round(c(sum(efa1$Vaccounted["Proportion Var", ]),
                          sum(efa2$Vaccounted["Proportion Var", ]),
                          sum(efa3$Vaccounted["Proportion Var", ])), 3),
  TLI  = round(c(efa1$TLI, efa2$TLI, efa3$TLI), 3),
  RMSEA = round(c(efa1$RMSEA[1], efa2$RMSEA[1], efa3$RMSEA[1]), 3),
  BIC  = round(c(efa1$BIC, efa2$BIC, efa3$BIC), 2)
)
write.csv(tab_afe_comp, file.path(DIR_TABLAS, "T05_comparacion_AFE_EROS8.csv"), row.names = FALSE)

cargas_afe2 <- as.data.frame(round(unclass(efa2$loadings), 3))
cargas_afe2$Item <- rownames(cargas_afe2)
cargas_afe2$Comunalidad <- round(efa2$communality, 3)
cargas_afe2$KMO_item <- round(kmo_res$MSAi, 3)
cargas_afe2 <- cargas_afe2[, c("Item", "ML1", "ML2", "Comunalidad", "KMO_item")]
write.csv(cargas_afe2, file.path(DIR_TABLAS, "T06_cargas_AFE_2F_EROS8.csv"), row.names = FALSE)

# Gráfico Scree + Análisis Paralelo
df_scree <- data.frame(
  Factor = 1:length(ev),
  Real = ev,
  Simulado = ap_res$fa.sim
)
p_scree <- ggplot(df_scree, aes(x = Factor)) +
  geom_line(aes(y = Real, color = "Autovalores reales"), linewidth = 1) +
  geom_point(aes(y = Real, color = "Autovalores reales"), size = 2.5) +
  geom_line(aes(y = Simulado, color = "Análisis paralelo (simulado)"), linetype = "dashed", linewidth = 0.9) +
  geom_hline(yintercept = 1, linetype = "dotted", color = "gray40") +
  scale_x_continuous(breaks = 1:8) +
  scale_color_manual(values = c("Autovalores reales" = "#1b4f72", "Análisis paralelo (simulado)" = "#c0392b")) +
  labs(title = "Gráfico de sedimentación y análisis paralelo (EROS-8, N = 289)",
       x = "Número de factor", y = "Autovalor (matriz policórica)", color = "") +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
ggsave(file.path(DIR_TABLAS, "F01_scree_paralelo_EROS8.png"), p_scree, width = 7, height = 4.5, dpi = 300)

# 3. AFC (WLSMV) y ESEM: separación estricta de índices convencionales, escalados y robustos
m_1f <- "EROS =~ P1 + P2 + P3 + P4 + P5 + P8 + P9 + P10"
m_2f <- "Factor1_Social =~ P1 + P3 + P4 + P8 + P10\nFactor2_Negativo =~ P2 + P5 + P9\nFactor1_Social ~~ Factor2_Negativo"
m_esem <- 'efa("b1")*F1 + efa("b1")*F2 =~ P1 + P2 + P3 + P4 + P5 + P8 + P9 + P10'

# Modelo histórico de 9 ítems (con P6) para trazabilidad
d9 <- df_analitica[, paste0("EROS_", c("P1","P2","P3","P4","P5","P6","P8","P9","P10"))]
names(d9) <- sub("^EROS_", "", names(d9))
m_2f_9 <- "Factor1_Social =~ P1 + P3 + P4 + P8 + P10\nFactor2_Negativo =~ P2 + P5 + P6 + P9\nFactor1_Social ~~ Factor2_Negativo"

fit_1f   <- cfa(m_1f,   data = d8, ordered = names(d8), estimator = "WLSMV", std.lv = TRUE)
fit_2f   <- cfa(m_2f,   data = d8, ordered = names(d8), estimator = "WLSMV", std.lv = TRUE)
fit_esem <- cfa(m_esem, data = d8, ordered = names(d8), estimator = "WLSMV", rotation = "geomin", std.lv = TRUE)
fit_2f9  <- cfa(m_2f_9, data = d9, ordered = names(d9), estimator = "WLSMV", std.lv = TRUE)

extraer_tres_tipos <- function(fit, nombre) {
  post_ok <- tryCatch(lavInspect(fit, "post.check"), error = function(e) FALSE)
  s <- fitMeasures(fit, c(
    "chisq", "df", "pvalue", "cfi", "tli", "rmsea", "rmsea.ci.lower", "rmsea.ci.upper", "srmr",
    "chisq.scaled", "df.scaled", "pvalue.scaled", "cfi.scaled", "tli.scaled", "rmsea.scaled", "rmsea.ci.lower.scaled", "rmsea.ci.upper.scaled",
    "cfi.robust", "tli.robust", "rmsea.robust", "rmsea.ci.lower.robust", "rmsea.ci.upper.robust"
  ))
  data.frame(
    Modelo = nombre,
    PostCheck_OK = isTRUE(post_ok),
    # Convencionales (no escalados)
    chisq_std = round(s["chisq"], 3), df_std = s["df"], p_std = signif(s["pvalue"], 3),
    CFI_std = round(s["cfi"], 3), TLI_std = round(s["tli"], 3),
    RMSEA_std = round(s["rmsea"], 3), RMSEA_CI90_std = sprintf("[%.3f, %.3f]", s["rmsea.ci.lower"], s["rmsea.ci.upper"]),
    SRMR = round(s["srmr"], 3),
    # Escalados (WLSMV)
    chisq_scaled = round(s["chisq.scaled"], 3), df_scaled = s["df.scaled"], p_scaled = signif(s["pvalue.scaled"], 3),
    CFI_scaled = round(s["cfi.scaled"], 3), TLI_scaled = round(s["tli.scaled"], 3),
    RMSEA_scaled = round(s["rmsea.scaled"], 3), RMSEA_CI90_scaled = sprintf("[%.3f, %.3f]", s["rmsea.ci.lower.scaled"], s["rmsea.ci.upper.scaled"]),
    # Robustos (Brosseau-Liard / Savalei)
    CFI_robust = round(s["cfi.robust"], 3), TLI_robust = round(s["tli.robust"], 3),
    RMSEA_robust = round(s["rmsea.robust"], 3), RMSEA_CI90_robust = sprintf("[%.3f, %.3f]", s["rmsea.ci.lower.robust"], s["rmsea.ci.upper.robust"]),
    row.names = NULL
  )
}

tab_afc <- rbind(
  extraer_tres_tipos(fit_1f,   "EROS-8 Unifactorial (WLSMV)"),
  extraer_tres_tipos(fit_2f,   "EROS-8 Bidimensional (WLSMV)"),
  extraer_tres_tipos(fit_esem, "EROS-8 ESEM Geomin 2F (WLSMV)"),
  extraer_tres_tipos(fit_2f9,  "EROS-9 Bidimensional histórico (WLSMV)")
)
write.csv(tab_afc, file.path(DIR_TABLAS, "T07_ajuste_AFC_ESEM_EROS8.csv"), row.names = FALSE)

# Cargas estandarizadas, correlación interfactorial y residuos del modelo CFA 2F
sol_2f <- standardizedSolution(fit_2f)
cargas_2f <- subset(sol_2f, op == "=~", select = c("lhs", "rhs", "est.std", "se", "pvalue"))
cargas_2f$est.std <- round(cargas_2f$est.std, 3)
cargas_2f$se <- round(cargas_2f$se, 3)
cargas_2f$R2 <- round(cargas_2f$est.std^2, 3)
write.csv(cargas_2f, file.path(DIR_TABLAS, "T08_cargas_AFC_2F_EROS8.csv"), row.names = FALSE)

cor_inter <- subset(sol_2f, op == "~~" & lhs != rhs, select = c("lhs", "rhs", "est.std", "se", "pvalue"))
write.csv(cor_inter, file.path(DIR_TABLAS, "T09_correlacion_interfactorial_EROS8.csv"), row.names = FALSE)

res_cor <- round(residuals(fit_2f, type = "cor")$cov, 3)
write.csv(res_cor, file.path(DIR_TABLAS, "T10_residuos_correlacion_AFC_2F_EROS8.csv"))

# Diferencia Satorra-Bentler 1F vs 2F
lrt_1v2 <- lavTestLRT(fit_1f, fit_2f)
print(tab_afc[, c("Modelo", "CFI_std", "RMSEA_std", "CFI_scaled", "RMSEA_scaled", "RMSEA_CI90_scaled", "CFI_robust", "RMSEA_robust", "SRMR")])
print(cargas_2f)
print(cor_inter)
