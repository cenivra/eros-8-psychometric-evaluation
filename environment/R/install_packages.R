# install_packages.R — Paquetes requeridos para reproducir los análisis de EROS-8
pkgs <- c(
  "readxl", "dplyr", "tidyr", "psych", "lavaan",
  "mirt", "boot", "ggplot2", "gridExtra", "openxlsx", "GPArotation"
)
missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) {
  install.packages(missing)
} else {
  message("Todos los paquetes requeridos ya están instalados.")
}
