# run_all.R — Ejecuta de punta a punta todos los análisis de Fase 2 (portable, solo lectura)
source(if (file.exists("scripts/R/common_paths.R")) "scripts/R/common_paths.R" else "../common_paths.R")
.paths <- resolve_eros_paths()
dir_scripts <- file.path(.paths$REPO_ROOT, "scripts", "R", "fase2")
dir_logs    <- .paths$DIR_LOGS
dir.create(dir_logs, recursive = TRUE, showWarnings = FALSE)

source(file.path(dir_scripts, "00_config_y_datos.R"), encoding = "UTF-8")

cat("=== 1. Codificación y sensibilidad ===\n")
source(file.path(dir_scripts, "01_codificacion_y_sensibilidad.R"), encoding = "UTF-8")

cat("\n=== 2. Análisis factorial (AFE, AFC, ESEM) ===\n")
source(file.path(dir_scripts, "02_analisis_factorial.R"), encoding = "UTF-8")

cat("\n=== 3. Fiabilidad y Test-Retest ===\n")
source(file.path(dir_scripts, "03_fiabilidad_y_test_retest.R"), encoding = "UTF-8")

cat("\n=== 4. Relaciones EROS-BADS y datos faltantes ===\n")
source(file.path(dir_scripts, "04_relaciones_eros_bads.R"), encoding = "UTF-8")

cat("\n=== 5. IRT e Invarianza ===\n")
source(file.path(dir_scripts, "05_irt_e_invarianza.R"), encoding = "UTF-8")

suppressPackageStartupMessages(library(openxlsx))
wb <- createWorkbook()
csvs <- sort(list.files(DIR_TABLAS, pattern = "^T[0-9]+_.*\\.csv$", full.names = TRUE))
for (f in csvs) {
  sh <- substr(sub("\\.csv$", "", basename(f)), 1, 31)
  addWorksheet(wb, sh)
  writeData(wb, sh, read.csv(f, check.names = FALSE))
}
saveWorkbook(wb, file.path(DIR_TABLAS, "TABLAS_FINALES_EROS8.xlsx"), overwrite = TRUE)

sink(file.path(dir_logs, "session_fase2.txt"))
cat("Fecha de ejecución:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), "\n")
print(sessionInfo())
sink()
cat("\n=== EJECUCIÓN FASE 2 FINALIZADA ===\n")
