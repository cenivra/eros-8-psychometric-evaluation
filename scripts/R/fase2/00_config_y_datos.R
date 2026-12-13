# 00_config_y_datos.R — Configuración centralizada y construcción de base analítica derivada (solo lectura de originales)
suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
})

# Rutas configurables (sin rutas fijas de usuario ni install.packages)
RAIZ_PROYECTO <- Sys.getenv("EROS_RAIZ", unset = "G:/Mi unidad/Validacion_BADS_Adicciones")
RUTA_MAESTRA  <- file.path(RAIZ_PROYECTO, "BADS_EROS.xlsx")
RUTA_REGISTRO <- Sys.getenv(
  "EROS_REGISTRO",
  unset = "G:/Mi unidad/Pacientes Under The Tree Potrerillos/Archivos excel/Registro Quincenal/Registro Quincenal BADS EROS ATQ.xlsx"
)

DIR_FASE2  <- file.path(RAIZ_PROYECTO, "Validacion EROS", "AUDITORIA_INTEGRAL_EROS", "FASE_2_RESULTADOS_DEFINITIVOS")
DIR_TABLAS <- file.path(DIR_FASE2, "06_TABLAS_Y_FIGURAS_FINALES")
DIR_RLIB   <- file.path(DIR_FASE2, "r_lib")

dir.create(DIR_TABLAS, recursive = TRUE, showWarnings = FALSE)
stopifnot(file.exists(RUTA_MAESTRA), file.exists(RUTA_REGISTRO))

# Carga de datos originales (solo lectura)
df_eros_raw <- as.data.frame(read_xlsx(RUTA_MAESTRA, sheet = "EROS"))
df_bads_raw <- as.data.frame(read_xlsx(RUTA_MAESTRA, sheet = "BADS"))
df_reg_raw  <- as.data.frame(read_xlsx(RUTA_REGISTRO, sheet = "EROS"))

# Verificación de integridad de IDs
stopifnot(nrow(df_eros_raw) == 289, nrow(df_bads_raw) == 289)
stopifnot(identical(df_eros_raw$ID, df_bads_raw$ID))

# Definición canónica de ítems EROS-8 y factores
ITEMS_EROS10 <- paste0("P", 1:10)
ITEMS_EROS8  <- c("P1", "P2", "P3", "P4", "P5", "P8", "P9", "P10")
ITEMS_F1     <- c("P1", "P3", "P4", "P8", "P10") # Reforzamiento social / disfrute (redacción directa)
ITEMS_F2     <- c("P2", "P5", "P9")              # Ítems redactados en negativo (captura directa vs invertida en sensibilidad)

# Nombres estandarizados E1..E10 para análisis psicométricos
eros_e_names <- function(df, cols = ITEMS_EROS10) {
  out <- df[, cols, drop = FALSE]
  names(out) <- sub("^P", "E", cols)
  out
}

# Reconstrucción de dimensiones BADS desde reactivos P1..P25 (reglas exactas verificadas en BADS_EROS.xlsx)
bads_act_items  <- c("P3", "P4", "P5", "P7", "P11", "P12", "P23")
bads_evit_items <- c("P8", "P9", "P10", "P13", "P14", "P15", "P24", "P25")
bads_trab_items <- c("P1", "P2", "P6", "P21", "P22")
bads_soc_items  <- c("P16", "P17", "P18", "P19", "P20")

# Base analítica derivada (N = 289)
df_analitica <- df_eros_raw[, c("ID", "Sexo", "Edad", "Tiempo_consumo", "Sustancia", "Trat_previos", ITEMS_EROS10, "EROS_Total")]
names(df_analitica)[match(ITEMS_EROS10, names(df_analitica))] <- paste0("EROS_", ITEMS_EROS10)
names(df_analitica)[names(df_analitica) == "EROS_Total"] <- "EROS10_Total_Excel"

# Puntuaciones EROS-8 (codificación tal como fue capturada en base maestra, na.rm = FALSE)
e8_cols <- paste0("EROS_", ITEMS_EROS8)
f1_cols <- paste0("EROS_", ITEMS_F1)
f2_cols <- paste0("EROS_", ITEMS_F2)

df_analitica$EROS8_Total <- rowSums(df_analitica[, e8_cols], na.rm = FALSE)
df_analitica$EROS8_F1    <- rowSums(df_analitica[, f1_cols], na.rm = FALSE)
df_analitica$EROS8_F2    <- rowSums(df_analitica[, f2_cols], na.rm = FALSE)
df_analitica$EROS_has_zero_E8 <- apply(df_analitica[, e8_cols], 1, function(r) any(r == 0, na.rm = TRUE))
df_analitica$EROS_all_zero    <- apply(df_analitica[, paste0("EROS_", ITEMS_EROS10)], 1, function(r) all(r == 0, na.rm = TRUE))

# Variante de sensibilidad A: ceros tratados como NA (escala teórica 1-4)
df_e8_zero_na <- df_analitica[, e8_cols]
df_e8_zero_na[df_e8_zero_na == 0] <- NA
df_analitica$EROS8_Total_zeroNA <- rowSums(df_e8_zero_na, na.rm = FALSE)
df_analitica$EROS8_F1_zeroNA    <- rowSums(df_e8_zero_na[, f1_cols], na.rm = FALSE)
df_analitica$EROS8_F2_zeroNA    <- rowSums(df_e8_zero_na[, f2_cols], na.rm = FALSE)

# Variante de sensibilidad B: invertir F2 (5 - X) sobre casos sin cero (asumiendo escala 1-4 sin invertir en captura)
df_e8_inv <- df_e8_zero_na
for (col in f2_cols) df_e8_inv[[col]] <- 5 - df_e8_inv[[col]]
df_analitica$EROS8_Total_invF2 <- rowSums(df_e8_inv, na.rm = FALSE)
df_analitica$EROS8_F2_invF2    <- rowSums(df_e8_inv[, f2_cols], na.rm = FALSE)

# Variables BADS: originales de Excel y reconstruidas desde reactivos (na.rm = FALSE)
df_analitica$BADS_Activacion_Excel <- df_bads_raw$Activacion
df_analitica$BADS_Evitacion_Excel  <- df_bads_raw$`Evitacion/Rumia`
df_analitica$BADS_Trabajo_Excel    <- df_bads_raw$`Afectacion del trabajo`
df_analitica$BADS_Social_Excel     <- df_bads_raw$`Afectacion de la vida social`

df_analitica$BADS_Activacion_Rec <- rowSums(df_bads_raw[, bads_act_items],  na.rm = FALSE)
df_analitica$BADS_Evitacion_Rec  <- rowSums(df_bads_raw[, bads_evit_items], na.rm = FALSE)
df_analitica$BADS_Trabajo_Rec    <- rowSums(df_bads_raw[, bads_trab_items], na.rm = FALSE)
df_analitica$BADS_Social_Rec     <- rowSums(df_bads_raw[, bads_soc_items],  na.rm = FALSE)

# Total BADS según Kanter et al. (2007): Activación + (48 - Evitación) + (30 - Trabajo) + (30 - Social)
df_analitica$BADS_Total25_Kanter <- df_analitica$BADS_Activacion_Rec +
  (48 - df_analitica$BADS_Evitacion_Rec) +
  (30 - df_analitica$BADS_Trabajo_Rec) +
  (30 - df_analitica$BADS_Social_Rec)

df_analitica$BADS_Activacion_Excel_NA <- is.na(df_analitica$BADS_Activacion_Excel)

write.csv(df_analitica, file.path(DIR_TABLAS, "base_analitica_eros_bads.csv"), row.names = FALSE)
