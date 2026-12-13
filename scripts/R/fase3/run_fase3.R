# run_fase3.R — Ejecución integral reproducible de la Fase 3 (portable, sin rutas absolutas)
source(if (file.exists("scripts/R/common_paths.R")) "scripts/R/common_paths.R" else "../common_paths.R")
.paths <- resolve_eros_paths()
dir_s    <- file.path(.paths$REPO_ROOT, "scripts", "R", "fase3")
dir_logs <- .paths$DIR_LOGS
dir.create(dir_logs, recursive = TRUE, showWarnings = FALSE)

source(file.path(dir_s, "00_datos_f3.R"), encoding = "UTF-8")

sink(file.path(dir_logs, "consola_fase3_reproduced.txt"), split = TRUE)
tryCatch({
  cat("=== 1. AFC, estimadores y sensibilidad a ceros ===\n")
  source(file.path(dir_s, "01_afc_y_ceros_f3.R"), encoding = "UTF-8")
  cat("\n=== 2. IRT (diagnóstico M2, escala 1-4 y 2D-GRM) ===\n")
  source(file.path(dir_s, "02_irt_f3.R"), encoding = "UTF-8")
  cat("\n=== 3. Fiabilidad, test-retest por intervalo y BADS ===\n")
  source(file.path(dir_s, "03_fiab_retest_bads_f3.R"), encoding = "UTF-8")
  cat("\n=== SESSION INFO ===\n")
  print(sessionInfo())
}, finally = {
  sink()
})
