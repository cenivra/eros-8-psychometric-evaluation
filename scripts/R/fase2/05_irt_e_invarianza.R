# 05_irt_e_invarianza.R — Evaluación IRT (GRM por subescala) y análisis de viabilidad de invarianza
if (!exists("df_analitica")) source(if (file.exists("scripts/R/fase2/00_config_y_datos.R")) "scripts/R/fase2/00_config_y_datos.R" else "00_config_y_datos.R")
if (nzchar(DIR_RLIB)) .libPaths(c(DIR_RLIB, .libPaths()))
suppressPackageStartupMessages({ library(mirt); library(ggplot2) })
set.seed(2026)

# Datos EROS-8 (muestra completa N=289, escala observada 0..4; ver Fase 3 para sensibilidad 1..4)
d8 <- df_analitica[, e8_cols]
names(d8) <- sub("^EROS_", "", names(d8))
f1 <- c("P1", "P3", "P4", "P8", "P10")
f2 <- c("P2", "P5", "P9")

# Como el modelo factorial es bidimensional (1F rechazado: RMSEA 0.177), se ajusta GRM por subescala
# Nota: mirt requiere valores consecutivos; los 14 ceros hacen que los datos tengan 5 categorías (0..4) con n muy bajo en 0
grm_f1 <- mirt(d8[, f1], model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)
grm_f2 <- mirt(d8[, f2], model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)
# También ajustamos GRM unidimensional sobre los 8 ítems para comparar con el antecedente histórico (con advertencia explícita)
grm_tot <- mirt(d8, model = 1, itemtype = "graded", SE = TRUE, verbose = FALSE)

extraer_irt <- function(mod, escala) {
  co <- as.data.frame(coef(mod, IRTpars = TRUE, simplify = TRUE)$items)
  co$Item <- rownames(co)
  co$Escala <- escala
  co$Fiab_marginal <- round(marginal_rxx(mod), 3)
  co
}

irt_f1  <- extraer_irt(grm_f1,  "Factor 1 (Social, 5 items)")
irt_f2  <- extraer_irt(grm_f2,  "Factor 2 (Negativo, 3 items)")
irt_tot <- extraer_irt(grm_tot, "EROS-8 Total (unidimensional violado - comparativo)")

tab_irt <- rbind(irt_f1, irt_f2, irt_tot)
num_cols <- sapply(tab_irt, is.numeric)
tab_irt[num_cols] <- lapply(tab_irt[num_cols], round, 3)
write.csv(tab_irt, file.path(DIR_TABLAS, "T18_parametros_IRT_GRM_EROS8.csv"), row.names = FALSE)

# Ajuste M2 si es estimable
m2_f1 <- tryCatch(M2(grm_f1), error = function(e) NULL)
m2_tot <- tryCatch(M2(grm_tot), error = function(e) NULL)
m2_df <- data.frame(
  Modelo = c("GRM Factor 1 (5 items)", "GRM Total EROS-8 (8 items)"),
  M2 = c(if(!is.null(m2_f1)) round(m2_f1$M2, 2) else NA, if(!is.null(m2_tot)) round(m2_tot$M2, 2) else NA),
  df = c(if(!is.null(m2_f1)) m2_f1$df else NA, if(!is.null(m2_tot)) m2_tot$df else NA),
  p  = c(if(!is.null(m2_f1)) signif(m2_f1$p, 3) else NA, if(!is.null(m2_tot)) signif(m2_tot$p, 3) else NA),
  RMSEA = c(if(!is.null(m2_f1)) round(m2_f1$RMSEA, 3) else NA, if(!is.null(m2_tot)) round(m2_tot$RMSEA, 3) else NA),
  CFI = c(if(!is.null(m2_f1)) round(m2_f1$CFI, 3) else NA, if(!is.null(m2_tot)) round(m2_tot$CFI, 3) else NA)
)
write.csv(m2_df, file.path(DIR_TABLAS, "T19_ajuste_M2_IRT_EROS8.csv"), row.names = FALSE)

# Curva de información del test (Factor 1 y Factor 2)
theta <- matrix(seq(-4, 4, length.out = 200))
df_info <- data.frame(
  theta = as.numeric(theta),
  Info_F1 = testinfo(grm_f1, theta),
  Info_F2 = testinfo(grm_f2, theta)
)
p_info <- ggplot(df_info, aes(x = theta)) +
  geom_line(aes(y = Info_F1, color = "Factor 1 (Social, 5 ítems)"), linewidth = 1) +
  geom_line(aes(y = Info_F2, color = "Factor 2 (Negativo, 3 ítems)"), linewidth = 1) +
  scale_color_manual(values = c("Factor 1 (Social, 5 ítems)" = "#1b4f72", "Factor 2 (Negativo, 3 ítems)" = "#d35400")) +
  labs(title = "Función de información del test (GRM por subescala, EROS-8)",
       x = expression(theta ~ "(rasgo latente)"), y = "Información I(θ)", color = "") +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom")
ggsave(file.path(DIR_TABLAS, "F04_informacion_IRT_subescalas.png"), p_info, width = 7, height = 4.5, dpi = 300)

# Invarianza: evaluación descriptiva de grupos disponibles (15 mujeres vs 274 hombres)
tab_sexo <- as.data.frame(table(df_analitica$Sexo, useNA = "ifany"))
names(tab_sexo) <- c("Sexo", "n")
tab_sexo$M_EROS8_Total <- sapply(tab_sexo$Sexo, function(s) {
  idx <- if (is.na(s)) is.na(df_analitica$Sexo) else (!is.na(df_analitica$Sexo) & df_analitica$Sexo == s)
  round(mean(df_analitica$EROS8_Total[idx], na.rm = TRUE), 2)
})
tab_sexo$DE_EROS8_Total <- sapply(tab_sexo$Sexo, function(s) {
  idx <- if (is.na(s)) is.na(df_analitica$Sexo) else (!is.na(df_analitica$Sexo) & df_analitica$Sexo == s)
  round(sd(df_analitica$EROS8_Total[idx], na.rm = TRUE), 2)
})
write.csv(tab_sexo, file.path(DIR_TABLAS, "T20_resumen_descriptivo_sexo_EROS8.csv"), row.names = FALSE)

print(tab_irt[, c("Escala", "Item", "a", "b1", "b2", "b3", "b4", "Fiab_marginal")])
print(m2_df)
print(tab_sexo)
