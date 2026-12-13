# common_paths.R — Resolución portable de rutas desde la raíz del repositorio (sin rutas personales)

find_repo_root <- function(start_dir = getwd()) {
  cur <- normalizePath(start_dir, winslash = "/", mustWork = FALSE)
  for (i in 1:10) {
    if (file.exists(file.path(cur, "config", "paths.example.toml")) &&
        dir.exists(file.path(cur, "provenance", "manifests"))) {
      return(cur)
    }
    parent <- dirname(cur)
    if (identical(parent, cur)) break
    cur <- parent
  }
  stop("No se encontró la raíz de Repositorio_Analisis_EROS desde: ", start_dir)
}

read_local_toml_paths <- function(toml_path) {
  out <- list()
  if (!file.exists(toml_path)) return(out)
  lines <- readLines(toml_path, warn = FALSE, encoding = "UTF-8")
  for (ln in lines) {
    ln <- trimws(ln)
    if (!nzchar(ln) || startsWith(ln, "#") || startsWith(ln, "[")) next
    m <- regexec('^([A-Za-z0-9_]+)\\s*=\\s*"(.*)"$', ln)
    parts <- regmatches(ln, m)[[1]]
    if (length(parts) == 3) {
      out[[parts[2]]] <- parts[3]
    }
  }
  out
}

resolve_eros_paths <- function() {
  # Detectar directorio de inicio desde --file= si se ejecuta vía Rscript
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  start_dir <- if (length(file_arg) > 0) dirname(sub("^--file=", "", file_arg[1])) else getwd()
  repo_root <- find_repo_root(start_dir)

  local_cfg <- read_local_toml_paths(file.path(repo_root, "config", "paths.local.toml"))

  ruta_maestra <- Sys.getenv("EROS_MAESTRA_PATH", unset = "")
  if (!nzchar(ruta_maestra) && !is.null(local_cfg$master_dataset)) {
    ruta_maestra <- local_cfg$master_dataset
  }

  ruta_registro <- Sys.getenv("EROS_REGISTRO_PATH", unset = "")
  if (!nzchar(ruta_registro) && !is.null(local_cfg$longitudinal_registry)) {
    ruta_registro <- local_cfg$longitudinal_registry
  }

  rlib_path <- Sys.getenv("EROS_RLIB_PATH", unset = "")
  if (!nzchar(rlib_path) && !is.null(local_cfg$r_lib)) {
    rlib_path <- local_cfg$r_lib
  }

  if (!nzchar(ruta_maestra) || !file.exists(ruta_maestra)) {
    stop("Defina EROS_MAESTRA_PATH (o config/paths.local.toml) apuntando a BADS_EROS.xlsx.")
  }
  if (!nzchar(ruta_registro) || !file.exists(ruta_registro)) {
    stop("Defina EROS_REGISTRO_PATH (o config/paths.local.toml) apuntando al registro quincenal (hoja EROS).")
  }

  list(
    REPO_ROOT      = repo_root,
    RUTA_MAESTRA   = normalizePath(ruta_maestra, winslash = "/"),
    RUTA_REGISTRO  = normalizePath(ruta_registro, winslash = "/"),
    DIR_RLIB       = if (nzchar(rlib_path) && dir.exists(rlib_path)) normalizePath(rlib_path, winslash = "/") else "",
    DIR_OUT_F2     = file.path(repo_root, "outputs", "reproduced", "fase2_tables"),
    DIR_OUT_F3     = file.path(repo_root, "outputs", "reproduced", "fase3_tables"),
    DIR_OUT_F4     = file.path(repo_root, "outputs", "reproduced", "fase4_figures"),
    DIR_LOGS       = file.path(repo_root, "provenance", "execution_logs")
  )
}
