# run_all.R — Ejecuta de punta a punta todos los análisis definitivos de EROS-8 (solo lectura de originales)
dir_scripts <- "G:/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_2_RESULTADOS_DEFINITIVOS/07_SCRIPTS_REPRODUCIBLES"
setwd(dir_scripts)

cat("=== 1. Codificación y sensibilidad ===\n")
source("01_codificacion_y_sensibilidad.R", encoding = "UTF-8")

cat("\n=== 2. Análisis factorial (AFE, AFC, ESEM) ===\n")
source("02_analisis_factorial.R", encoding = "UTF-8")

cat("\n=== 3. Fiabilidad y Test-Retest ===\n")
source("03_fiabilidad_y_test_retest.R", encoding = "UTF-8")

cat("\n=== 4. Relaciones EROS-BADS y datos faltantes ===\n")
source("04_relaciones_eros_bads.R", encoding = "UTF-8")

cat("\n=== 5. IRT e Invarianza ===\n")
source("05_irt_e_invarianza.R", encoding = "UTF-8")

# Consolidar todas las tablas T01..T20 en un único libro XLSX
suppressPackageStartupMessages(library(openxlsx))
wb <- createWorkbook()
csvs <- sort(list.files(DIR_TABLAS, pattern = "^T[0-9]+_.*\\.csv$", full.names = TRUE))
for (f in csvs) {
  sh <- substr(sub("\\.csv$", "", basename(f)), 1, 31)
  addWorksheet(wb, sh)
  writeData(wb, sh, read.csv(f, check.names = FALSE))
}
saveWorkbook(wb, file.path(DIR_TABLAS, "TABLAS_FINALES_EROS8.xlsx"), overwrite = TRUE)

# Registro de versiones y dependencias
sink(file.path(dir_scripts, "REGISTRO_VERSIONES_DEPENDENCIAS.txt"))
cat("Fecha de ejecución:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), "\n")
cat("RUTA_MAESTRA:", RUTA_MAESTRA, "\n")
cat("RUTA_REGISTRO:", RUTA_REGISTRO, "\n")
print(sessionInfo())
sink()

cat("\n=== EJECUCIÓN COMPLETA FINALIZADA ===\n")
