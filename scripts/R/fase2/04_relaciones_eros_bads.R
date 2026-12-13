# 04_relaciones_eros_bads.R — Análisis exhaustivo EROS-8 <-> BADS, datos faltantes (57 casos), multiplicidad e influyentes
source(file.path("G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES", "00_config_y_datos.R"))
suppressPackageStartupMessages({ library(boot); library(ggplot2) })
set.seed(2026)

# 1. Comparación de los 57 casos con Activacion = NA en Excel vs 232 con Activacion disponible
df <- df_analitica
g_na <- df$BADS_Activacion_Excel_NA

comp_num <- function(var, label) {
  x0 <- df[[var]][!g_na]; x1 <- df[[var]][g_na]
  x0 <- x0[!is.na(x0)];   x1 <- x1[!is.na(x1)]
  wt <- wilcox.test(x1, x0)
  tt <- t.test(x1, x0)
  data.frame(
    Variable = label,
    n_con_Activacion = length(x0), M_con = round(mean(x0), 2), DE_con = round(sd(x0), 2),
    n_sin_Activacion = length(x1), M_sin = round(mean(x1), 2), DE_sin = round(sd(x1), 2),
    p_t = round(tt$p.value, 4), p_Wilcoxon = round(wt$p.value, 4)
  )
}

tab_missing <- rbind(
  comp_num("Edad", "Edad (años)"),
  comp_num("Tiempo_consumo", "Tiempo de consumo"),
  comp_num("Trat_previos", "Tratamientos previos"),
  comp_num("EROS8_Total", "EROS-8 Total"),
  comp_num("EROS8_F1", "EROS-8 Factor 1 (Social)"),
  comp_num("EROS8_F2", "EROS-8 Factor 2 (Negativo)"),
  comp_num("BADS_Activacion_Rec", "BADS Activación (reconstruida de ítems)"),
  comp_num("BADS_Evitacion_Rec", "BADS Evitación/Rumia (reconstruida)"),
  comp_num("BADS_Trabajo_Rec", "BADS Afectación del trabajo (reconstruida)"),
  comp_num("BADS_Social_Rec", "BADS Afectación vida social (reconstruida)")
)
write.csv(tab_missing, file.path(DIR_TABLAS, "T15_comparacion_57_sin_Activacion_Excel.csv"), row.names = FALSE)

# Prueba exacta de Fisher para Sexo y Sustancia (NA vs no NA)
p_sexo <- fisher.test(table(g_na, df$Sexo))$p.value
p_sust <- chisq.test(table(g_na, df$Sustancia), simulate.p.value = TRUE, B = 2000)$p.value
write.csv(data.frame(Variable = c("Sexo", "Sustancia"), p_valor = round(c(p_sexo, p_sust), 4)),
          file.path(DIR_TABLAS, "T16_comparacion_categoricas_57_NA.csv"), row.names = FALSE)

# 2. Correlaciones EROS-8 x BADS: (A) Excel original (N=232 completos) vs (B) Reconstruido de ítems (disponibles N=288/289)
eros_vars <- c("EROS8_Total", "EROS8_F1", "EROS8_F2")
bads_rec_vars <- c("BADS_Activacion_Rec", "BADS_Evitacion_Rec", "BADS_Trabajo_Rec", "BADS_Social_Rec", "BADS_Total25_Kanter")
bads_xl_vars  <- c("BADS_Activacion_Excel", "BADS_Evitacion_Excel", "BADS_Trabajo_Excel", "BADS_Social_Excel")

boot_spearman <- function(dat, idx) cor(dat[idx, 1], dat[idx, 2], method = "spearman")

analizar_par <- function(ev, bv, data_sub, etiqueta) {
  ok <- complete.cases(data_sub[, c(ev, bv)])
  x <- data_sub[[ev]][ok]; y <- data_sub[[bv]][ok]
  n <- length(x)
  cp <- cor.test(x, y, method = "pearson")
  cs <- suppressWarnings(cor.test(x, y, method = "spearman"))
  bs <- boot(cbind(x, y), boot_spearman, R = 1000)
  bci <- tryCatch(boot.ci(bs, type = "perc")$percent[4:5], error = function(e) c(NA, NA))
  # Sensibilidad a puntos influyentes (Cook's D > 4/n en regresión simple y ~ x)
  fit_lm <- lm(y ~ x)
  cd <- cooks.distance(fit_lm)
  n_inf <- sum(cd > (4 / n), na.rm = TRUE)
  r_no_inf <- if (n_inf > 0) cor(x[cd <= 4 / n], y[cd <= 4 / n]) else unname(cp$estimate)
  data.frame(
    Bloque = etiqueta,
    EROS = ev,
    BADS = bv,
    N_efectivo = n,
    Pearson_r = round(unname(cp$estimate), 3),
    Pearson_IC95 = sprintf("[%.3f, %.3f]", cp$conf.int[1], cp$conf.int[2]),
    Pearson_p = cp$p.value,
    Spearman_rho = round(unname(cs$estimate), 3),
    Spearman_IC95_boot = sprintf("[%.3f, %.3f]", bci[1], bci[2]),
    Spearman_p = cs$p.value,
    N_influyentes_Cook = n_inf,
    Pearson_r_sin_influyentes = round(r_no_inf, 3)
  )
}

res_rec <- do.call(rbind, lapply(eros_vars, function(ev) {
  do.call(rbind, lapply(bads_rec_vars, function(bv) analizar_par(ev, bv, df, "BADS_Reconstruido_N288_289")))
}))
res_rec$p_Pearson_Holm <- round(p.adjust(res_rec$Pearson_p, method = "holm"), 4)
res_rec$p_Pearson_FDR  <- round(p.adjust(res_rec$Pearson_p, method = "BH"), 4)
res_rec$Pearson_p      <- signif(res_rec$Pearson_p, 4)
res_rec$Spearman_p     <- signif(res_rec$Spearman_p, 4)

# Casos completos en Excel original (N=232)
df_cc232 <- df[!is.na(df$BADS_Activacion_Excel), ]
res_xl <- do.call(rbind, lapply(eros_vars, function(ev) {
  do.call(rbind, lapply(bads_xl_vars, function(bv) analizar_par(ev, bv, df_cc232, "BADS_Excel_Completos_N232")))
}))
res_xl$p_Pearson_Holm <- round(p.adjust(res_xl$Pearson_p, method = "holm"), 4)
res_xl$p_Pearson_FDR  <- round(p.adjust(res_xl$Pearson_p, method = "BH"), 4)
res_xl$Pearson_p      <- signif(res_xl$Pearson_p, 4)
res_xl$Spearman_p     <- signif(res_xl$Spearman_p, 4)

tab_cor <- rbind(res_rec, res_xl)
write.csv(tab_cor, file.path(DIR_TABLAS, "T17_correlaciones_EROS8_BADS.csv"), row.names = FALSE)

# 3. Heatmap de correlaciones (BADS reconstruido)
mat_plot <- res_rec[, c("EROS", "BADS", "Pearson_r", "p_Pearson_FDR")]
mat_plot$label <- sprintf("%.2f%s", mat_plot$Pearson_r, ifelse(mat_plot$p_Pearson_FDR < 0.05, "*", ""))
p_hm <- ggplot(mat_plot, aes(x = BADS, y = EROS, fill = Pearson_r)) +
  geom_tile(color = "white") +
  geom_text(aes(label = label), size = 4, fontface = "bold") +
  scale_fill_gradient2(low = "#c0392b", mid = "white", high = "#1b4f72", midpoint = 0, limits = c(-0.5, 0.5)) +
  labs(title = "Correlaciones EROS-8 vs dimensiones BADS reconstruidas (N = 288–289)",
       subtitle = "* p_FDR < 0.05 (control de multiplicidad Benjamini-Hochberg sobre 15 pruebas)",
       x = "", y = "", fill = "r de Pearson") +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 25, hjust = 1))
ggsave(file.path(DIR_TABLAS, "F03_heatmap_EROS8_BADS.png"), p_hm, width = 8, height = 4.2, dpi = 300)

print(tab_missing[, c("Variable", "n_con_Activacion", "M_con", "n_sin_Activacion", "M_sin", "p_Wilcoxon")])
print(res_rec[, c("EROS", "BADS", "N_efectivo", "Pearson_r", "Pearson_IC95", "p_Pearson_FDR", "Spearman_rho", "Pearson_r_sin_influyentes")])
