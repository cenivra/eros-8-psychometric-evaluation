# run_fase3.R — Ejecución integral reproducible de la Fase 3 (respeta EROS_RAIZ y cierra sink de forma segura)
raiz <- Sys.getenv("EROS_RAIZ", unset = "G:/Mi unidad/Validacion_BADS_Adicciones")
dir_s <- file.path(raiz, "Validacion EROS/AUDITORIA_INTEGRAL_EROS/FASE_3_CIERRE_VALIDACION/scripts")
setwd(dir_s)

sink("../consola_fase3.txt", split = TRUE)
tryCatch({
  cat("=== 1. AFC, estimadores y sensibilidad a ceros ===\n")
  source("01_afc_y_ceros_f3.R", encoding = "UTF-8")
  cat("\n=== 2. IRT (diagnóstico M2, escala 1-4 y 2D-GRM) ===\n")
  source("02_irt_f3.R", encoding = "UTF-8")
  cat("\n=== 3. Fiabilidad, test-retest por intervalo y BADS ===\n")
  source("03_fiab_retest_bads_f3.R", encoding = "UTF-8")
  cat("\n=== SESSION INFO ===\n")
  print(sessionInfo())
}, finally = {
  sink()
})
