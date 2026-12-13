# 00_datos_f3.R — Carga en solo lectura y puntuación definitiva EROS-8 (sin re-inversión en R)
suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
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
DIR_F2_RLIB   <- .paths$DIR_RLIB
DIR_F2_TABLAS <- .paths$DIR_OUT_F2
DIR_F3        <- .paths$DIR_OUT_F3
DIR_FIG       <- file.path(DIR_F3, "figuras")
if (nzchar(DIR_F2_RLIB)) .libPaths(c(DIR_F2_RLIB, .libPaths()))
dir.create(DIR_F3, recursive = TRUE, showWarnings = FALSE)
dir.create(DIR_FIG, recursive = TRUE, showWarnings = FALSE)
stopifnot(file.exists(RUTA_MAESTRA), file.exists(RUTA_REGISTRO))

df_eros_raw <- as.data.frame(read_xlsx(RUTA_MAESTRA, sheet = "EROS"))
df_bads_raw <- as.data.frame(read_xlsx(RUTA_MAESTRA, sheet = "BADS"))
df_reg_raw  <- as.data.frame(read_xlsx(RUTA_REGISTRO, sheet = "EROS"))

stopifnot(nrow(df_eros_raw) == 289, nrow(df_bads_raw) == 289, identical(df_eros_raw$ID, df_bads_raw$ID))

ITEMS_EROS10 <- paste0("P", 1:10)
ITEMS_EROS8  <- c("P1", "P2", "P3", "P4", "P5", "P8", "P9", "P10")
ITEMS_F1     <- c("P1", "P3", "P4", "P8", "P10")
ITEMS_F2     <- c("P2", "P5", "P9")

# BADS reconstruida directamente desde reactivos P1..P25 (sin usar fórmulas externas rotas de Excel)
bads_act_items  <- c("P3", "P4", "P5", "P7", "P11", "P12", "P23")
bads_evit_items <- c("P8", "P9", "P10", "P13", "P14", "P15", "P24", "P25")
bads_trab_items <- c("P1", "P2", "P6", "P21", "P22")
bads_soc_items  <- c("P16", "P17", "P18", "P19", "P20")

df_f3 <- df_eros_raw[, c("ID", "Sexo", "Edad", "Tiempo_consumo", "Sustancia", "Trat_previos", ITEMS_EROS10)]
names(df_f3)[match(ITEMS_EROS10, names(df_f3))] <- paste0("EROS_", ITEMS_EROS10)

e8_cols <- paste0("EROS_", ITEMS_EROS8)
f1_cols <- paste0("EROS_", ITEMS_F1)
f2_cols <- paste0("EROS_", ITEMS_F2)

# Puntuación EROS-8 directa (sin re-inversión)
df_f3$EROS8_Total <- rowSums(df_f3[, e8_cols], na.rm = FALSE)
df_f3$EROS8_F1    <- rowSums(df_f3[, f1_cols], na.rm = FALSE)
df_f3$EROS8_F2    <- rowSums(df_f3[, f2_cols], na.rm = FALSE)

# Indicadores de ceros (escala real del formulario = 1 a 4)
df_f3$n_ceros_E10 <- apply(df_f3[, paste0("EROS_", ITEMS_EROS10)], 1, function(r) sum(r == 0, na.rm = TRUE))
df_f3$n_ceros_E8  <- apply(df_f3[, e8_cols], 1, function(r) sum(r == 0, na.rm = TRUE))
df_f3$todo_cero   <- df_f3$n_ceros_E10 == 10

# BADS reconstruidas (N = 288 completos; ID 258 tiene NA en P20..P25)
df_f3$BADS_Activacion <- rowSums(df_bads_raw[, bads_act_items],  na.rm = FALSE)
df_f3$BADS_Evitacion  <- rowSums(df_bads_raw[, bads_evit_items], na.rm = FALSE)
df_f3$BADS_Trabajo    <- rowSums(df_bads_raw[, bads_trab_items], na.rm = FALSE)
df_f3$BADS_Social     <- rowSums(df_bads_raw[, bads_soc_items],  na.rm = FALSE)
df_f3$BADS_Total_Kanter <- df_f3$BADS_Activacion +
  (48 - df_f3$BADS_Evitacion) + (30 - df_f3$BADS_Trabajo) + (30 - df_f3$BADS_Social)
