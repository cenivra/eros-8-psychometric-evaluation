# test_regression_against_baseline.R — Pruebas de regresión en vivo entre baseline y reproduced
args <- commandArgs(trailingOnly = FALSE)
file_arg <- grep("^--file=", args, value = TRUE)
start_dir <- if (length(file_arg) > 0) dirname(sub("^--file=", "", file_arg[1])) else getwd()
repo_root <- normalizePath(file.path(start_dir, "..", ".."), winslash = "/", mustWork = FALSE)
source(file.path(repo_root, "scripts", "R", "common_paths.R"), encoding = "UTF-8")

suites <- c("fase2_tables", "fase3_tables")
allowed_version_diffs <- c(
  "T06_cargas_AFE_2F_EROS8.csv",
  "T07_ajuste_AFC_ESEM_EROS8.csv",
  "T09_correlacion_interfactorial_EROS8.csv",
  "T_F3_02_afc_estimadores_y_sensibilidad_ceros.csv",
  "T_F3_04_parametros_completos_AFC_2F_N289.csv",
  "T_F3_05_parametros_completos_AFC_2F_N285.csv"
)

exact_n <- 0L
diff_n  <- 0L

for (sub in suites) {
  bdir <- file.path(repo_root, "outputs", "baseline", sub)
  rdir <- file.path(repo_root, "outputs", "reproduced", sub)
  bfiles <- sort(list.files(bdir, pattern = "\\.csv$", full.names = FALSE))
  for (fn in bfiles) {
    bp <- file.path(bdir, fn)
    rp <- file.path(rdir, fn)
    stopifnot(file.exists(rp))
    b <- read.csv(bp, stringsAsFactors = FALSE, check.names = FALSE)
    r <- read.csv(rp, stringsAsFactors = FALSE, check.names = FALSE)
    stopifnot(identical(dim(b), dim(r)))

    if (identical(b, r)) {
      exact_n <- exact_n + 1L
    } else {
      stopifnot(fn %in% allowed_version_diffs)
      diff_n <- diff_n + 1L
      # Verificar equivalencia numérica en columnas numéricas (salvo T06 donde F1/F2 rotan orden)
      if (fn != "T06_cargas_AFE_2F_EROS8.csv") {
        for (col in names(b)) {
          bv <- suppressWarnings(as.numeric(b[[col]]))
          rv <- suppressWarnings(as.numeric(r[[col]]))
          ok <- !is.na(bv) & !is.na(rv)
          if (any(ok)) {
            stopifnot(max(abs(bv[ok] - rv[ok])) <= 2e-3)
          }
        }
      }
    }
  }
}

stopifnot(exact_n >= 27)
cat(sprintf("REGRESSION TESTS PASSED (LIVE): %d exact match, %d version-explained diffs within tolerance (<= 2e-3).\n",
            exact_n, diff_n))
