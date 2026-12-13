# generar_figuras_manuscrito.R — Generación reproducible de figuras principales (1–4) y suplementarias (S1–S3)
suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(grid)
  library(gridExtra)
})

.find_common <- function() {
  for (cand in c("scripts/R/common_paths.R", "../common_paths.R", "../../scripts/R/common_paths.R")) {
    if (file.exists(cand)) return(cand)
  }
  stop("No se encontró scripts/R/common_paths.R")
}
source(.find_common())
.paths <- resolve_eros_paths()
REPO_ROOT     <- .paths$REPO_ROOT
RUTA_MAESTRA  <- .paths$RUTA_MAESTRA
RUTA_REGISTRO <- .paths$RUTA_REGISTRO
DIR_F2        <- .paths$DIR_OUT_F2
DIR_F3        <- .paths$DIR_OUT_F3
DIR_F4        <- .paths$DIR_OUT_F4
DIR_LOGS      <- .paths$DIR_LOGS
if (nzchar(.paths$DIR_RLIB)) .libPaths(c(.paths$DIR_RLIB, .libPaths()))
suppressPackageStartupMessages(library(mirt))
dir.create(DIR_F4, recursive = TRUE, showWarnings = FALSE)
dir.create(DIR_LOGS, recursive = TRUE, showWarnings = FALSE)
stopifnot(file.exists(RUTA_MAESTRA), file.exists(RUTA_REGISTRO))

# Helper de exportación multipformato (PNG 300 dpi, PDF vectorial, SVG vectorial)
guardar_fig <- function(plot_obj, dir_out, nombre_base, w, h) {
  dir.create(dir_out, recursive = TRUE, showWarnings = FALSE)
  ggsave(file.path(dir_out, paste0(nombre_base, ".png")), plot_obj, width = w, height = h, dpi = 300, bg = "white")
  ggsave(file.path(dir_out, paste0(nombre_base, ".pdf")), plot_obj, width = w, height = h, device = cairo_pdf, bg = "white")
  svg(file.path(dir_out, paste0(nombre_base, ".svg")), width = w, height = h, bg = "white")
  tryCatch(print(plot_obj), finally = dev.off())
}

# Paleta accesible (Okabe-Ito) y tema editorial sobrio
COL_F1   <- "#0072B2"
COL_F2   <- "#D55E00"
COL_TOT  <- "#4D4D4D"
COL_GRAY <- "#666666"
tema_ed <- theme_minimal(base_size = 10.5) +
  theme(
    panel.background = element_rect(fill = "white", color = NA),
    plot.background  = element_rect(fill = "white", color = NA),
    panel.grid.minor = element_blank(),
    axis.title       = element_text(color = "#111111"),
    axis.text        = element_text(color = "#222222"),
    legend.position  = "bottom"
  )

# ==============================================================================
# FIGURA 1: Modelo factorial bidimensional correlacionado de EROS-8 (AFC WLSMV)
# ==============================================================================
par_afc <- read.csv(file.path(DIR_F3, "T_F3_04_parametros_completos_AFC_2F_N289.csv"))
cargas  <- par_afc[par_afc$op == "=~", ]
cor_f12 <- par_afc[par_afc$op == "~~" & par_afc$lhs != par_afc$rhs, "std.all"][1]

# Coordenadas limpias sin cruces: latentes arriba (y = 7.2), reactivos abajo (y = 2.0)
items_ord <- c("P1", "P3", "P4", "P8", "P10", "P2", "P5", "P9")
x_items   <- c(1.0, 2.3, 3.6, 4.9, 6.2,   8.0, 9.3, 10.6)
df_obs <- data.frame(
  item = items_ord,
  x = x_items,
  y = 2.1,
  factor = c(rep("F1", 5), rep("F2", 3)),
  stringsAsFactors = FALSE
)
df_obs <- merge(df_obs, cargas[, c("rhs", "std.all")], by.x = "item", by.y = "rhs", sort = FALSE)
df_obs$err <- round(1 - df_obs$std.all^2, 3)

df_lat <- data.frame(
  nombre = c("F1\nReforzamiento\nsocial / disfrute", "F2\nÍtems negativos\n(recodificados)"),
  x = c(3.6, 9.3),
  y = 7.2,
  col = c(COL_F1, COL_F2)
)

# Polígonos para óvalos de latentes
make_oval <- function(cx, cy, rx, ry, n = 80) {
  t <- seq(0, 2 * pi, length.out = n)
  data.frame(x = cx + rx * cos(t), y = cy + ry * sin(t))
}
ov1 <- make_oval(3.6, 7.2, 1.55, 1.05); ov1$id <- "F1"
ov2 <- make_oval(9.3, 7.2, 1.55, 1.05); ov2$id <- "F2"
df_ov <- rbind(ov1, ov2)

# Segmentos latente -> observado y posición de etiqueta (a 55% del recorrido para evitar cruces)
df_edges <- df_obs
df_edges$x_start <- ifelse(df_edges$factor == "F1", 3.6, 9.3)
df_edges$y_start <- 7.2 - 1.05
df_edges$y_end   <- 2.1 + 0.50
df_edges$lx <- df_edges$x_start + 0.58 * (df_edges$x - df_edges$x_start)
df_edges$ly <- df_edges$y_start + 0.58 * (df_edges$y_end - df_edges$y_start)
df_edges$col <- ifelse(df_edges$factor == "F1", COL_F1, COL_F2)

p1 <- ggplot() +
  # Correlación interfactorial curva arriba
  geom_curve(aes(x = 5.15, y = 7.4, xend = 7.75, yend = 7.4),
             curvature = -0.32, linewidth = 0.8, color = "#222222",
             arrow = arrow(ends = "both", length = unit(0.18, "cm"), type = "closed")) +
  annotate("label", x = 6.45, y = 8.48, label = sprintf("r = %.3f", cor_f12),
           size = 3.5, fontface = "bold", fill = "white", label.size = 0) +
  # Flechas factor -> ítem
  geom_segment(data = df_edges, aes(x = x_start, y = y_start, xend = x, yend = y_end, color = col),
               linewidth = 0.7, arrow = arrow(length = unit(0.16, "cm"), type = "closed")) +
  geom_label(data = df_edges, aes(x = lx, y = ly, label = sprintf("%.3f", std.all)),
             size = 3.0, fill = "white", label.size = 0, label.padding = unit(0.12, "lines")) +
  # Cajas de ítems observados
  geom_rect(data = df_obs, aes(xmin = x - 0.50, xmax = x + 0.50, ymin = y - 0.48, ymax = y + 0.48,
                               color = ifelse(factor == "F1", COL_F1, COL_F2)),
            fill = "white", linewidth = 0.8) +
  geom_text(data = df_obs, aes(x = x, y = y, label = item), size = 3.5, fontface = "bold", color = "#111111") +
  # Flechas de residuo (1 - R^2) debajo de cada ítem
  geom_segment(data = df_obs, aes(x = x, y = 0.85, xend = x, yend = y - 0.50),
               linewidth = 0.5, color = COL_GRAY, arrow = arrow(length = unit(0.13, "cm"), type = "closed")) +
  geom_text(data = df_obs, aes(x = x, y = 0.55, label = sprintf("e = %.2f", err)),
            size = 2.7, color = "#444444") +
  # Óvalos latentes
  geom_polygon(data = df_ov, aes(x = x, y = y, group = id, color = ifelse(id == "F1", COL_F1, COL_F2)),
               fill = "white", linewidth = 0.95) +
  geom_text(data = df_lat, aes(x = x, y = y, label = nombre), size = 3.3, fontface = "bold", color = "#111111", lineheight = 1.05) +
  scale_color_identity() +
  coord_cartesian(xlim = c(0.2, 11.4), ylim = c(0.2, 9.0), expand = FALSE) +
  theme_void() +
  theme(plot.background = element_rect(fill = "white", color = NA),
        panel.background = element_rect(fill = "white", color = NA))

guardar_fig(p1, file.path(DIR_F4, "02_FIGURA_1_MODELO_AFC"), "Figura1_Modelo_AFC_EROS8", 9.0, 5.2)

# ==============================================================================
# FIGURA 2: Asociaciones entre dimensiones de EROS-8 y BADS (N = 288)
# ==============================================================================
tab_bads <- read.csv(file.path(DIR_F2, "T17_correlaciones_EROS8_BADS.csv"))
b_sub <- tab_bads[tab_bads$Bloque == "BADS_Reconstruido_N288_289", ]

# Extraer IC 95% de la columna texto "[lwr, upr]"
ci_mat <- do.call(rbind, lapply(strsplit(gsub("\\[|\\]", "", b_sub$Pearson_IC95), ","), as.numeric))
b_sub$ci_lwr <- ci_mat[, 1]
b_sub$ci_upr <- ci_mat[, 2]
b_sub$sig_fdr <- ifelse(b_sub$p_Pearson_FDR < 0.05, "Significativa (p_FDR < 0.05)", "No significativa (p_FDR ≥ 0.05)")

b_sub$EROS_lbl <- factor(b_sub$EROS,
  levels = c("EROS8_F1", "EROS8_F2", "EROS8_Total"),
  labels = c("Factor 1: Reforzamiento social/disfrute", "Factor 2: Ítems negativos recodificados", "EROS-8 Total")
)
b_sub$BADS_lbl <- factor(b_sub$BADS,
  levels = rev(c("BADS_Activacion_Rec", "BADS_Evitacion_Rec", "BADS_Trabajo_Rec", "BADS_Social_Rec", "BADS_Total25_Kanter")),
  labels = rev(c("BADS Activación (+)", "BADS Evitación/Rumia (−)", "BADS Afectación laboral (−)", "BADS Afectación social (−)", "BADS Total Kanter (+)"))
)
b_sub$lbl_r <- sprintf("%.3f [%.3f, %.3f]", b_sub$Pearson_r, b_sub$ci_lwr, b_sub$ci_upr)

p2 <- ggplot(b_sub, aes(x = Pearson_r, y = BADS_lbl, color = EROS_lbl, shape = sig_fdr)) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "#777777", linewidth = 0.6) +
  geom_errorbarh(aes(xmin = ci_lwr, xmax = ci_upr), height = 0.22, linewidth = 0.7) +
  geom_point(size = 2.8, fill = "white", stroke = 1.0) +
  geom_text(aes(x = 0.50, label = lbl_r), hjust = 0, size = 2.9, color = "#222222", show.legend = FALSE) +
  facet_grid(EROS_lbl ~ ., switch = "y") +
  scale_color_manual(values = c(COL_F1, COL_F2, COL_TOT), guide = "none") +
  scale_shape_manual(values = c("Significativa (p_FDR < 0.05)" = 16, "No significativa (p_FDR ≥ 0.05)" = 1)) +
  scale_x_continuous(limits = c(-0.38, 0.85), breaks = seq(-0.3, 0.4, by = 0.1),
                     labels = function(x) sprintf("%.1f", x)) +
  labs(x = "Correlación de Pearson (r) e IC 95 % (N = 288)", y = NULL, shape = NULL) +
  tema_ed +
  theme(
    strip.text.y.left = element_text(angle = 0, face = "bold", hjust = 1, size = 9.5),
    strip.placement = "outside",
    panel.grid.major.y = element_line(color = "#EEEEEE"),
    panel.spacing = unit(0.8, "lines")
  )

guardar_fig(p2, file.path(DIR_F4, "03_FIGURA_2_ASOCIACIONES_BADS"), "Figura2_Asociaciones_EROS8_BADS", 8.5, 5.8)

# ==============================================================================
# FIGURA 3: Estabilidad temporal y concordancia Test-Retest (EROS-8, n = 46)
# ==============================================================================
df_reg <- as.data.frame(read_xlsx(RUTA_REGISTRO, sheet = "EROS"))
items_e8 <- c("P1", "P2", "P3", "P4", "P5", "P8", "P9", "P10")
for (p in items_e8) df_reg[[p]] <- suppressWarnings(as.numeric(df_reg[[p]]))
df_reg$EROS8_Total <- rowSums(df_reg[, items_e8], na.rm = FALSE)
df_reg$Fecha_dt <- as.Date(suppressWarnings(as.numeric(df_reg$Fecha)), origin = "1899-12-30")

t1 <- df_reg[df_reg$Tiempo == "T1", c("ID", "Fecha_dt", "EROS8_Total")]
t3 <- df_reg[df_reg$Tiempo == "T3", c("ID", "Fecha_dt", "EROS8_Total")]
tr <- merge(t1, t3, by = "ID", suffixes = c("_T1", "_T3"))
tr <- tr[complete.cases(tr[, c("EROS8_Total_T1", "EROS8_Total_T3")]), ]
tr$Media <- (tr$EROS8_Total_T1 + tr$EROS8_Total_T3) / 2
tr$Dif   <- tr$EROS8_Total_T3 - tr$EROS8_Total_T1

tab_tr <- read.csv(file.path(DIR_F3, "T_F3_11_test_retest_sensibilidad_intervalo.csv"))
r_tr   <- tab_tr[tab_tr$Submuestra == "Completa (7-377 d)" & tab_tr$Medida == "EROS-8 Total", ]
md     <- mean(tr$Dif); sdd <- sd(tr$Dif)
loa_l  <- md - 1.96 * sdd; loa_u <- md + 1.96 * sdd

p3a <- ggplot(tr, aes(x = EROS8_Total_T1, y = EROS8_Total_T3)) +
  geom_abline(intercept = 0, slope = 1, linetype = "dashed", color = "#666666", linewidth = 0.7) +
  geom_point(color = COL_F1, size = 2.3, alpha = 0.8) +
  annotate("text", x = 32.4, y = 10.6, hjust = 1, vjust = 0, size = 3.0, color = "#111111",
           label = sprintf("n = %d hombres\nICC(2,1) = %.3f %s\nMediana intervalo = 28 d (7–377 d)",
                           r_tr$N, r_tr$ICC_2_1, r_tr$ICC_IC95)) +
  coord_equal(xlim = c(10, 33), ylim = c(10, 33)) +
  labs(title = "A. Dispersión T1 frente a T3", x = "EROS-8 Total en T1", y = "EROS-8 Total en T3") +
  tema_ed + theme(plot.title = element_text(size = 10.5, face = "bold"))

p3b <- ggplot(tr, aes(x = Media, y = Dif)) +
  geom_hline(yintercept = 0, linetype = "dotted", color = "#888888", linewidth = 0.5) +
  geom_hline(yintercept = md, color = COL_F2, linewidth = 0.8) +
  geom_hline(yintercept = loa_u, linetype = "dashed", color = COL_F2, linewidth = 0.7) +
  geom_hline(yintercept = loa_l, linetype = "dashed", color = COL_F2, linewidth = 0.7) +
  geom_point(color = COL_F1, size = 2.3, alpha = 0.8) +
  annotate("text", x = 13.0, y = loa_u + 0.9, hjust = 0, size = 2.9, color = COL_F2,
           label = sprintf("+1.96 DE = %.2f", loa_u)) +
  annotate("text", x = 13.0, y = md + 0.9, hjust = 0, size = 2.9, color = COL_F2,
           label = sprintf("Media = +%.2f", md)) +
  annotate("text", x = 13.0, y = loa_l - 1.1, hjust = 0, size = 2.9, color = COL_F2,
           label = sprintf("−1.96 DE = %.2f", loa_l)) +
  annotate("text", x = 30.8, y = -8.5, hjust = 1, size = 2.9, color = "#222222",
           label = sprintf("EEM = %.2f | MDC95 = %.2f", r_tr$EEM, r_tr$MDC_95)) +
  scale_x_continuous(limits = c(12.5, 31.5)) +
  scale_y_continuous(limits = c(-9.5, 14.0)) +
  labs(title = "B. Gráfico de Bland-Altman", x = "Media (T1 + T3) / 2", y = "Diferencia (T3 − T1)") +
  tema_ed + theme(plot.title = element_text(size = 10.5, face = "bold"))

p3 <- arrangeGrob(p3a, p3b, ncol = 2)
dir.create(file.path(DIR_F4, "04_FIGURA_3_TEST_RETEST"), recursive = TRUE, showWarnings = FALSE)
ggsave(file.path(DIR_F4, "04_FIGURA_3_TEST_RETEST", "Figura3_TestRetest_EROS8.png"), p3, width = 9.5, height = 4.4, dpi = 300, bg = "white")
ggsave(file.path(DIR_F4, "04_FIGURA_3_TEST_RETEST", "Figura3_TestRetest_EROS8.pdf"), p3, width = 9.5, height = 4.4, device = cairo_pdf, bg = "white")
svg(file.path(DIR_F4, "04_FIGURA_3_TEST_RETEST", "Figura3_TestRetest_EROS8.svg"), width = 9.5, height = 4.4, bg = "white")
tryCatch(grid.draw(p3), finally = dev.off())

# ==============================================================================
# FIGURA 4: Distribución de categorías de respuesta en EROS-8 (escala 1-4, N = 285)
# ==============================================================================
df_eros <- as.data.frame(read_xlsx(RUTA_MAESTRA, sheet = "EROS"))
d8_raw  <- df_eros[, items_e8]
d8_285  <- d8_raw[apply(d8_raw, 1, function(r) all(r > 0)), , drop = FALSE]
stopifnot(nrow(d8_285) == 285)

df_dist <- d8_285 %>%
  pivot_longer(cols = everything(), names_to = "Item", values_to = "Resp") %>%
  count(Item, Resp) %>%
  group_by(Item) %>%
  mutate(Pct = 100 * n / sum(n)) %>%
  ungroup()

df_dist$Factor <- ifelse(df_dist$Item %in% c("P1", "P3", "P4", "P8", "P10"),
                         "Factor 1: Reforzamiento social/disfrute",
                         "Factor 2: Ítems negativos (recodificados)")
df_dist$Item <- factor(df_dist$Item, levels = rev(c("P1", "P3", "P4", "P8", "P10", "P2", "P5", "P9")))
df_dist$Resp <- factor(df_dist$Resp, levels = c(1, 2, 3, 4),
                       labels = c("1: Totalmente en desacuerdo", "2: En desacuerdo", "3: De acuerdo", "4: Totalmente de acuerdo"))

p4 <- ggplot(df_dist, aes(x = Pct, y = Item, fill = Resp)) +
  geom_col(width = 0.7, color = "white", linewidth = 0.3, position = position_stack(reverse = TRUE)) +
  geom_text(aes(label = ifelse(Pct >= 6, sprintf("%.1f%%", Pct), "")),
            position = position_stack(vjust = 0.5, reverse = TRUE), size = 2.9, color = "white", fontface = "bold") +
  facet_grid(Factor ~ ., scales = "free_y", space = "free_y") +
  scale_fill_manual(values = c("#D55E00", "#E69F00", "#56B4E9", "#0072B2")) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(x = "Porcentaje de respuestas (N = 285, escala 1–4 sin ceros espurios)", y = NULL, fill = NULL) +
  tema_ed +
  theme(strip.text.y = element_text(angle = 0, face = "bold", hjust = 0),
        legend.position = "bottom") +
  guides(fill = guide_legend(nrow = 2))

guardar_fig(p4, file.path(DIR_F4, "05_FIGURA_4_DISTRIBUCION_REACTIVOS"), "Figura4_Distribucion_Reactivos_EROS8", 8.5, 4.8)

# ==============================================================================
# SUPLEMENTO S1 y S2: Curvas ICC (2D-GRM) y Curvas de Información (N = 285)
# ==============================================================================
d8_1a4 <- d8_285
mod_2d <- mirt(d8_1a4, model = "F1 = 1,3,4,6,8\nF2 = 2,5,7\nCOV = F1*F2", itemtype = "graded", verbose = FALSE)
theta_g <- seq(-3.5, 3.5, length.out = 150)

# Extraer curvas de probabilidad condicionadas fijando el otro factor en 0 (theta_otro = 0)
icc_list <- lapply(1:8, function(idx) {
  it_nm <- colnames(d8_1a4)[idx]
  is_f1 <- it_nm %in% c("P1", "P3", "P4", "P8", "P10")
  Th <- if (is_f1) cbind(theta_g, 0) else cbind(0, theta_g)
  pr <- probtrace(extract.item(mod_2d, idx), Th)
  data.frame(
    Item = it_nm,
    Factor = ifelse(is_f1, "Factor 1 (θ1; θ2 = 0)", "Factor 2 (θ2; θ1 = 0)"),
    Theta = theta_g,
    Cat1 = pr[, 1], Cat2 = pr[, 2], Cat3 = pr[, 3], Cat4 = pr[, 4]
  )
})
df_icc <- bind_rows(icc_list) %>%
  pivot_longer(cols = starts_with("Cat"), names_to = "Categoria", values_to = "Prob")
df_icc$Categoria <- factor(df_icc$Categoria, levels = c("Cat1", "Cat2", "Cat3", "Cat4"),
                           labels = c("Cat. 1", "Cat. 2", "Cat. 3", "Cat. 4"))
df_icc$Item <- factor(df_icc$Item, levels = c("P1", "P3", "P4", "P8", "P10", "P2", "P5", "P9"))

ps1 <- ggplot(df_icc, aes(x = Theta, y = Prob, color = Categoria)) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~ Factor + Item, ncol = 4) +
  scale_color_manual(values = c("#D55E00", "#E69F00", "#56B4E9", "#0072B2")) +
  labs(x = "Rasgo latente (θ)", y = "Probabilidad P(X = k | θ)", color = "Categoría") +
  tema_ed

guardar_fig(ps1, file.path(DIR_F4, "06_FIGURAS_SUPLEMENTARIAS"), "FiguraS1_ICC_2D_GRM_EROS8", 9.0, 5.2)

# S2: Información del test por subescala (exploratorio)
grm_f1 <- mirt(d8_1a4[, c("P1", "P3", "P4", "P8", "P10")], model = 1, itemtype = "graded", verbose = FALSE)
grm_f2 <- mirt(d8_1a4[, c("P2", "P5", "P9")], model = 1, itemtype = "graded", verbose = FALSE)
df_inf <- data.frame(
  Theta = theta_g,
  `Factor 1 (5 ítems, α=0.801)` = testinfo(grm_f1, matrix(theta_g)),
  `Factor 2 (3 ítems, α=0.634)` = testinfo(grm_f2, matrix(theta_g)),
  check.names = FALSE
) %>% pivot_longer(-Theta, names_to = "Subescala", values_to = "Info")

ps2 <- ggplot(df_inf, aes(x = Theta, y = Info, color = Subescala)) +
  geom_line(linewidth = 0.95) +
  scale_color_manual(values = c(COL_F1, COL_F2)) +
  labs(x = "Rasgo latente (θ)", y = "Información del test I(θ)", color = NULL) +
  tema_ed

guardar_fig(ps2, file.path(DIR_F4, "06_FIGURAS_SUPLEMENTARIAS"), "FiguraS2_Informacion_IRT_Subescalas", 7.2, 4.2)

# ==============================================================================
# SUPLEMENTO S3: Comparación de sensibilidad del AFC 2F (estimadores y muestras)
# ==============================================================================
tab_afc <- read.csv(file.path(DIR_F3, "T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv"))
afc_sub <- tab_afc[tab_afc$Modelo != "1F (N=289, 0-4)" & tab_afc$Modelo != "2F sin ID 88 (N=288)", ]
afc_sub$Condicion <- factor(
  paste0(afc_sub$Modelo, " — ", afc_sub$Estimador),
  levels = rev(paste0(afc_sub$Modelo, " — ", afc_sub$Estimador))
)
ci_s <- do.call(rbind, lapply(strsplit(gsub("\\[|\\]", "", afc_sub$RMSEA_CI90_scaled), ","), as.numeric))
ci_r <- do.call(rbind, lapply(strsplit(gsub("\\[|\\]", "", afc_sub$RMSEA_CI90_robust), ","), as.numeric))

df_s3 <- rbind(
  data.frame(Condicion = afc_sub$Condicion, Tipo = "Escalado", Indice = "CFI", est = afc_sub$CFI_scaled, lwr = NA, upr = NA),
  data.frame(Condicion = afc_sub$Condicion, Tipo = "Robusto",  Indice = "CFI", est = afc_sub$CFI_robust, lwr = NA, upr = NA),
  data.frame(Condicion = afc_sub$Condicion, Tipo = "Escalado", Indice = "RMSEA (IC 90%)", est = afc_sub$RMSEA_scaled, lwr = ci_s[,1], upr = ci_s[,2]),
  data.frame(Condicion = afc_sub$Condicion, Tipo = "Robusto",  Indice = "RMSEA (IC 90%)", est = afc_sub$RMSEA_robust, lwr = ci_r[,1], upr = ci_r[,2])
)

ps3 <- ggplot(df_s3, aes(x = est, y = Condicion, color = Tipo, shape = Tipo)) +
  geom_errorbarh(data = subset(df_s3, !is.na(lwr)), aes(xmin = lwr, xmax = upr),
                 height = 0.2, position = position_dodge(width = 0.45), linewidth = 0.65) +
  geom_point(size = 2.6, position = position_dodge(width = 0.45)) +
  facet_wrap(~ Indice, scales = "free_x") +
  scale_color_manual(values = c("Escalado" = COL_F1, "Robusto" = COL_F2)) +
  labs(x = "Valor del índice", y = NULL, color = "Tipo de índice", shape = "Tipo de índice") +
  tema_ed

guardar_fig(ps3, file.path(DIR_F4, "06_FIGURAS_SUPLEMENTARIAS"), "FiguraS3_Sensibilidad_AFC_Estimadores", 8.8, 4.2)

# Registro de sesión
sink(file.path(DIR_LOGS, "sessionInfo_figuras_reproduced.txt"))
cat("Fecha:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), "\n")
print(sessionInfo())
sink()
cat("FIGURAS GENERADAS CORRECTAMENTE.\n")
