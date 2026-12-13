# ======================================================================
# VALIDACIÓN PSICOMÉTRICA COMPLETA DE LA ESCALA EROS
# ======================================================================
# Autor: Lauro Gutiérrez C. 
# Fecha: 2026
# ======================================================================

# ----------------------------------------------------------------------
# 0. CONFIGURACIÓN INICIAL Y CARGA DE PAQUETES
# ----------------------------------------------------------------------

# Directorio de trabajo (ajústalo si es necesario)
setwd("C:/Users/saraq/Mi unidad/Validacion_BADS_Adicciones/Validacion EROS")

# Archivo 1: Base maestra (transversal, N=141)
ruta_maestra <- "C:/Users/saraq/Mi unidad/Validacion_BADS_Adicciones/BADS_EROS.xlsx"

# Archivo 2: Registro quincenal (longitudinal, para test-retest)
ruta_registro <- "C:/Users/saraq/Mi unidad/Pacientes Under The Tree Potrerillos/Archivos excel/Registro Quincenal/Registro Quincenal BADS EROS ATQ.xlsx"

# Paquetes necesarios
required_pkgs <- c(
  "psych", "lavaan", "semTools", "GPArotation", "nFactors", "mice",
  "dplyr", "readxl", "ggplot2", "corrplot", "mirt", "ltm", "eRm",
  "gridExtra", "reshape2", "scales", "pwr", "pROC", "ppcor"
)

# Instalar los que falten
new_pkgs <- required_pkgs[!(required_pkgs %in% installed.packages()[,"Package"])]
if(length(new_pkgs)) install.packages(new_pkgs)

# Cargar todos
invisible(lapply(required_pkgs, library, character.only = TRUE))

# ----------------------------------------------------------------------
# 1. CARGA DE DATOS
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("1. CARGA DE DATOS\n")
cat("====================================================================\n")

ruta <- "C:/Users/saraq/Mi unidad/Validacion_BADS_Adicciones/BADS_EROS.xlsx"

# Hoja EROS
df_eros <- read_xlsx(ruta, sheet = "EROS")
cat("✓ Datos EROS cargados:", nrow(df_eros), "participantes\n")

# Hoja BADS (si existe)
df_bads <- read_xlsx(ruta, sheet = "BADS")
cat("✓ Datos BADS cargados:", nrow(df_bads), "participantes\n")

# Definir ítems originales (P1 a P10)
items_originales <- paste0("P", 1:10)
cat("\nÍtems originales EROS:\n")
print(items_originales)

# Verificar que existen
existentes <- items_originales[items_originales %in% names(df_eros)]
if(length(existentes) < length(items_originales)) {
  warning("Algunos ítems no están en el dataframe: ",
          setdiff(items_originales, existentes))
}

# Seleccionar solo los ítems
df_items <- df_eros[items_originales]

# --- Base de registro quincenal (longitudinal) ---
# Asumo que la hoja se llama "EROS" o "Hoja1". Ajústalo si tiene otro nombre.
df_registro <- read_xlsx(ruta_registro, sheet = "EROS")  # o sheet = "EROS"
cat("✓ Registro quincenal EROS cargado:", nrow(df_registro), "registros\n")

# Ver nombres de columnas para identificar ID, Tiempo, PD
cat("\nNombres de columnas en el registro:\n")
print(names(df_registro))


# ----------------------------------------------------------------------
# 2. ANÁLISIS DESCRIPTIVO Y MISSING
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("2. ANÁLISIS DESCRIPTIVO Y MISSING\n")
cat("====================================================================\n")

# Descriptivos básicos
cat("\nEstadísticos descriptivos:\n")
print(psych::describe(df_items))

# Valores missing
missing_count <- colSums(is.na(df_items))
missing_percent <- 100 * missing_count / nrow(df_items)
cat("\nValores missing por ítem:\n")
missing_info <- data.frame(
  Item = items_originales,
  N_Missing = missing_count,
  Percent_Missing = round(missing_percent, 2)
)
print(missing_info)

# Imputación si es necesario (PMM para ordinales)
if(any(missing_count > 0)) {
  cat("\nRealizando imputación con mice (PMM)...\n")
  imp <- mice(df_items, m = 1, method = "pmm", maxit = 10, seed = 123)
  df_items <- complete(imp, 1)
  cat("Missing después de imputación:", sum(is.na(df_items)), "\n")
}

# Convertir a numérico para análisis posteriores
df_items_num <- as.data.frame(lapply(df_items, as.numeric))

# ----------------------------------------------------------------------
# 3. ANÁLISIS DE ÍTEMS
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("3. ANÁLISIS DE ÍTEMS\n")
cat("====================================================================\n")

# Matriz de correlaciones policóricas
poly_corr <- polychoric(df_items)$rho
rownames(poly_corr) <- colnames(poly_corr) <- items_originales

# Estadísticos por ítem
item_stats <- data.frame(
  Item = items_originales,
  Media = colMeans(df_items_num, na.rm = TRUE),
  SD = apply(df_items_num, 2, sd, na.rm = TRUE),
  Asimetria = apply(df_items_num, 2, psych::skew, na.rm = TRUE),
  Curtosis = apply(df_items_num, 2, psych::kurtosi, na.rm = TRUE)
)

# Correlación ítem-total corregida (eliminando el ítem)
item_total_corr <- sapply(seq_along(items_originales), function(i) {
  total_sin_i <- rowSums(df_items_num[, -i], na.rm = TRUE)
  cor(df_items_num[, i], total_sin_i, use = "complete.obs")
})
item_stats$r.corregida <- round(item_total_corr, 3)

# Alfa si se elimina el ítem
alpha_full <- psych::alpha(df_items_num, na.rm = TRUE)
item_stats$alpha.sin.item <- round(alpha_full$alpha.drop$raw_alpha, 3)

cat("\nEstadísticos de ítems:\n")
print(item_stats, digits = 3)

# Identificar ítems problemáticos
problemas <- item_stats[item_stats$r.corregida < 0.30, "Item"]
if(length(problemas) > 0) {
  cat("\n⚠️ Ítems con correlación ítem-total < 0.30:", paste(problemas, collapse = ", "), "\n")
} else {
  cat("\n✅ Todos los ítems tienen correlación ítem-total ≥ 0.30\n")
}

# Gráfico de correlaciones policóricas
corrplot(poly_corr, method = "color", type = "upper", tl.col = "black",
         title = "Matriz de correlaciones policóricas")

# --- FIABILIDAD ADICIONAL: OMEGA BASADO EN POLICÓRICAS ---
cat("\n--- FIABILIDAD BASADA EN MATRIZ POLICÓRICA ---\n")
omega_poly <- tryCatch(
  suppressWarnings(psych::omega(poly_corr, nfactors = 1, plot = FALSE, title = "Omega EROS (todos los ítems)")),
  error = function(e) NULL
)
if(!is.null(omega_poly)) {
  cat("Omega total (asumiendo unidimensionalidad):", round(omega_poly$omega.tot, 3), "\n")
  # Con 1 factor, omega jerárquico no es interpretable, por eso no se muestra.
} else {
  cat("No se pudo calcular omega con la matriz policórica.\n")
}

# ----------------------------------------------------------------------
# 4. ANÁLISIS FACTORIAL EXPLORATORIO (AFE)
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("4. ANÁLISIS FACTORIAL EXPLORATORIO\n")
cat("====================================================================\n")

# Adecuación muestral
KMO_result <- KMO(poly_corr)
cat("\nKMO general:", round(KMO_result$MSA, 3), "\n")
cat("KMO por ítem:\n"); print(round(KMO_result$MSAi, 3))

bartlett <- cortest.bartlett(poly_corr, n = nrow(df_items))
cat("\nTest de esfericidad de Bartlett:\n")
cat("  χ² =", round(bartlett$chisq, 2), ", gl =", bartlett$df,
    ", p =", format.pval(bartlett$p.value, digits = 4), "\n")

# Determinación del número de factores
ev <- eigen(poly_corr)$values
cat("\nAutovalores:\n"); print(round(ev, 3))

parallel <- fa.parallel(poly_corr, n.obs = nrow(df_items), fm = "ml",
                        fa = "fa", n.iter = 100, plot = TRUE)
cat("\nAnálisis paralelo sugiere", parallel$nfact, "factores\n")

# AFE con 1, 2 y 3 factores (rotación oblicua)
efa_1 <- fa(poly_corr, nfactors = 1, fm = "ml", rotate = "oblimin", n.obs = nrow(df_items))
efa_2 <- fa(poly_corr, nfactors = 2, fm = "ml", rotate = "oblimin", n.obs = nrow(df_items))
efa_3 <- fa(poly_corr, nfactors = 3, fm = "ml", rotate = "oblimin", n.obs = nrow(df_items))

# Función para mostrar resultados
mostrar_efa <- function(efa, titulo) {
  cat("\n", titulo, "\n")
  cargas <- as.data.frame(unclass(efa$loadings))
  cargas[abs(cargas) < 0.3] <- NA
  print(round(cargas, 3))
  cat("\nComunalidades:\n"); print(round(efa$communality, 3))
  cat("\nVarianza explicada:\n")
  print(round(efa$Vaccounted, 3))
}

mostrar_efa(efa_1, "--- 1 FACTOR ---")
mostrar_efa(efa_2, "--- 2 FACTORES ---")
mostrar_efa(efa_3, "--- 3 FACTORES ---")

# Comparación de modelos
comparacion_afe <- data.frame(
  Modelo = c("1 factor", "2 factores", "3 factores"),
  BIC = c(efa_1$BIC, efa_2$BIC, efa_3$BIC),
  RMSEA = c(efa_1$RMSEA[1], efa_2$RMSEA[1], efa_3$RMSEA[1]),
  TLI = c(efa_1$TLI, efa_2$TLI, efa_3$TLI)
)
cat("\nComparación de modelos AFE:\n")
print(comparacion_afe, digits = 3)

# Solución recomendada (basada en análisis paralelo)
solucion_recom <- parallel$nfact
cat("\nSolución recomendada:", solucion_recom, "factores (según análisis paralelo)\n")

# =====================================================================
# 5. ANÁLISIS FACTORIAL CONFIRMATORIO Y ESEM
# =====================================================================
cat("\n====================================================================\n")
cat("5. ANÁLISIS FACTORIAL CONFIRMATORIO Y ESEM\n")
cat("====================================================================\n")

# Renombrar columnas a EROS1...EROS10 para claridad
names(df_items) <- paste0("EROS", 1:10)
df_items_num <- setNames(df_items_num, paste0("EROS", 1:10))
items_eros <- paste0("EROS", 1:10)

# Modelo 1: unifactorial
modelo_1f <- '
  EROS =~ EROS1 + EROS2 + EROS3 + EROS4 + EROS5 + EROS6 + EROS7 + EROS8 + EROS9 + EROS10
'

# Modelo 2: dos factores según AFE (estructura teórica inicial)
modelo_2f <- '
  Factor1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  Factor2 =~ EROS2 + EROS5 + EROS6 + EROS7 + EROS9
  Factor1 ~~ Factor2
'

# Modelo final (simplificado, sin EROS7)
modelo_final <- '
  Factor1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  Factor2 =~ EROS2 + EROS5 + EROS6 + EROS9
  Factor1 ~~ Factor2
'
items_final <- c("EROS1", "EROS2", "EROS3", "EROS4", "EROS5", "EROS6", "EROS8", "EROS9", "EROS10")

# Modelo ESEM con dos factores (todas las cargas libres)
modelo_esem <- '
  efa("block1")*Factor1 + efa("block1")*Factor2 =~
    EROS1 + EROS2 + EROS3 + EROS4 + EROS5 + EROS6 + EROS8 + EROS9 + EROS10
'

# ----------------------------------------------------------------------
# Función para ajustar CFA con variables ordinales
# ----------------------------------------------------------------------
ajustar_cfa <- function(modelo, datos, items_ord = NULL, estimator = "WLSMV") {
  if(!is.null(items_ord)) {
    fit <- tryCatch(
      cfa(modelo, data = datos, ordered = items_ord, estimator = estimator,
          std.lv = TRUE, control = list(iter.max = 2000), check.gradient = FALSE),
      error = function(e) NULL
    )
  } else {
    fit <- tryCatch(
      cfa(modelo, data = datos, estimator = "MLR", std.lv = TRUE,
          control = list(iter.max = 2000), check.gradient = FALSE),
      error = function(e) NULL
    )
  }
  if(!is.null(fit) && lavInspect(fit, "converged")) return(fit) else return(NULL)
}

# Ajustar modelos CFA
cat("\nAjustando modelos CFA...\n")
fit_1f <- ajustar_cfa(modelo_1f, df_items, items_eros)
fit_2f <- ajustar_cfa(modelo_2f, df_items, items_eros)
fit_final <- ajustar_cfa(modelo_final, df_items[, items_final], items_final)

# Ajustar modelo ESEM (requiere semTools actualizado)
cat("\nAjustando modelo ESEM con rotación geomin...\n")
fit_esem <- tryCatch(
  cfa(modelo_esem, data = df_items[, items_final],
      ordered = items_final, estimator = "WLSMV",
      rotation = "geomin", std.lv = TRUE),
  error = function(e) {
    cat("\n⚠️ Error al ajustar ESEM:", e$message, "\n")
    return(NULL)
  }
)

if(!is.null(fit_esem) && lavInspect(fit_esem, "converged")) {
  cat("✅ Modelo ESEM convergió correctamente\n")
} else {
  cat("❌ El modelo ESEM no convergió\n")
  fit_esem <- NULL
}

# ----------------------------------------------------------------------
# Función para extraer índices de ajuste robustos
# ----------------------------------------------------------------------
extraer_fit <- function(fit) {
  if(is.null(fit)) return(rep(NA, 9))
  indices <- c("chisq.scaled", "df.scaled", "pvalue.scaled",
               "cfi.robust", "tli.robust", "rmsea.robust",
               "rmsea.ci.lower.robust", "rmsea.ci.upper.robust", "srmr")
  medidas <- fitMeasures(fit, indices)
  names(medidas) <- c("chisq", "df", "pvalue", "cfi", "tli", "rmsea",
                      "rmsea.ci.lower", "rmsea.ci.upper", "srmr")
  return(medidas)
}

# Extraer índices
ind_1f   <- extraer_fit(fit_1f)
ind_2f   <- extraer_fit(fit_2f)
ind_final<- extraer_fit(fit_final)
ind_esem <- extraer_fit(fit_esem)

# Tabla comparativa
tabla_modelos <- data.frame(
  Modelo = c("Unifactorial", "Dos factores (AFE)", "Modelo final (sin EROS7)", "ESEM"),
  CFI    = round(c(ind_1f["cfi"], ind_2f["cfi"], ind_final["cfi"], ind_esem["cfi"]), 3),
  TLI    = round(c(ind_1f["tli"], ind_2f["tli"], ind_final["tli"], ind_esem["tli"]), 3),
  RMSEA  = round(c(ind_1f["rmsea"], ind_2f["rmsea"], ind_final["rmsea"], ind_esem["rmsea"]), 3),
  SRMR   = round(c(ind_1f["srmr"], ind_2f["srmr"], ind_final["srmr"], ind_esem["srmr"]), 3)
)

cat("\n====================================================================\n")
cat("ÍNDICES DE AJUSTE DE LOS MODELOS (robustos)\n")
cat("====================================================================\n")
print(tabla_modelos)

# Selección automática del mejor modelo (basado en CFI)
modelos_list <- list(Unifactorial = fit_1f, AFE = fit_2f, Final = fit_final, ESEM = fit_esem)
cfis <- sapply(modelos_list, function(f) if(!is.null(f)) fitMeasures(f, "cfi.robust") else NA)
best_name <- names(which.max(cfis))
best_fit <- modelos_list[[best_name]]
assign("fit_best", best_fit, envir = .GlobalEnv)
cat("\n✅ El mejor modelo según CFI es:", best_name, "\n")
cat("   Se ha guardado como 'fit_best' para análisis posteriores.\n")

# Si el mejor modelo es ESEM, mostrar las cargas rotadas
if(best_name == "ESEM" && !is.null(fit_esem)) {
  cat("\n====================================================================\n")
  cat("CARGAS FACTORIALES ROTADAS - MODELO ESEM\n")
  cat("====================================================================\n")
  cargas_esem <- standardizedSolution(fit_esem)
  cargas_esem <- cargas_esem[cargas_esem$op == "=~", c("lhs", "rhs", "est.std")]
  cargas_esem$est.std <- round(cargas_esem$est.std, 3)
  print(cargas_esem, row.names = FALSE)
  cat("\nNota: En ESEM se permiten cargas cruzadas entre factores.\n")
}

# =====================================================================
# 6. ANÁLISIS DE FIABILIDAD (MEJORADO CON COMPARACIÓN ALFA-OMEGA)
# =====================================================================
cat("\n====================================================================\n")
cat("6. ANÁLISIS DE FIABILIDAD\n")
cat("====================================================================\n")

# Crear carpeta para resultados si no existe
if(!dir.exists("resultados")) {
  dir.create("resultados")
  cat("\n📁 Carpeta 'resultados' creada para guardar archivos.\n")
}

# Asegurar que tenemos un modelo para análisis de fiabilidad
if(!exists("fit_best") || is.null(fit_best)) {
  if(exists("fit_esem") && !is.null(fit_esem)) {
    fit_best <- fit_esem
    cat("\nUsando modelo ESEM como referencia (mejor ajuste disponible).\n")
  } else if(exists("fit_final") && !is.null(fit_final)) {
    fit_best <- fit_final
    cat("\nUsando modelo final (sin EROS7) como referencia.\n")
  } else if(exists("fit_2f") && !is.null(fit_2f)) {
    fit_best <- fit_2f
    cat("\nUsando modelo de dos factores (AFE) como referencia.\n")
  } else {
    stop("No hay ningún modelo CFA/ESEM disponible para análisis de fiabilidad.")
  }
}

# Extraer todas las cargas estandarizadas
cargas <- standardizedSolution(fit_best)
cargas <- subset(cargas, op == "=~")

# Si es ESEM, determinar el factor principal de cada ítem (carga más alta en valor absoluto)
if(!is.null(fit_best@Options$rotation)) {
  cat("\nModelo ESEM detectado. Asignando cada ítem al factor con carga principal.\n")
  
  items_unicos <- unique(cargas$rhs)
  asignacion <- data.frame(
    item = items_unicos,
    factor = NA,
    carga_principal = NA
  )
  
  for(i in seq_along(items_unicos)) {
    item <- items_unicos[i]
    cargas_item <- cargas[cargas$rhs == item, ]
    idx_max <- which.max(abs(cargas_item$est.std))
    asignacion$factor[i] <- as.character(cargas_item$lhs[idx_max])
    asignacion$carga_principal[i] <- cargas_item$est.std[idx_max]
  }
  
  cat("\nAsignación de ítems a factores (carga principal):\n")
  print(asignacion)
  
  f1_items <- asignacion$item[asignacion$factor == unique(cargas$lhs)[1]]
  f2_items <- asignacion$item[asignacion$factor == unique(cargas$lhs)[2]]
  
} else {
  # Modelo CFA puro
  factores <- unique(cargas$lhs)
  if(length(factores) < 2) stop("El modelo no tiene al menos dos factores.")
  f1_items <- cargas$rhs[cargas$lhs == factores[1]]
  f2_items <- cargas$rhs[cargas$lhs == factores[2]]
}

# Verificar que las subescalas tengan al menos 2 ítems
if(length(f1_items) < 2) warning("El Factor1 tiene menos de 2 ítems; los cálculos de alfa pueden no ser fiables.")
if(length(f2_items) < 2) warning("El Factor2 tiene menos de 2 ítems; los cálculos de alfa pueden no ser fiables.")

cat("\nÍtems en el modelo:\n")
cat("Factor1 (", unique(cargas$lhs)[1], "): ", paste(f1_items, collapse = ", "), "\n", sep = "")
cat("Factor2 (", unique(cargas$lhs)[2], "): ", paste(f2_items, collapse = ", "), "\n", sep = "")

# ----------------------------------------------------------------------
# Alfa de Cronbach (total y subescalas)
# ----------------------------------------------------------------------
alpha_total <- suppressWarnings(psych::alpha(df_items[, unique(cargas$rhs)], check.keys = TRUE))
alpha_f1 <- suppressWarnings(psych::alpha(df_items[, f1_items], check.keys = TRUE))
alpha_f2 <- suppressWarnings(psych::alpha(df_items[, f2_items], check.keys = TRUE))

cat("\nAlfa de Cronbach total (escala completa):", round(alpha_total$total$raw_alpha, 3))
cat("\nAlfa de Cronbach Factor1:", round(alpha_f1$total$raw_alpha, 3))
cat("\nAlfa de Cronbach Factor2:", round(alpha_f2$total$raw_alpha, 3))

# ----------------------------------------------------------------------
# Alfa ordinal (policórico) y Omega policórico por subescala
# ----------------------------------------------------------------------
cat("\n\n------------------------------------------------------------")
cat("\nFIABILIDAD BASADA EN MATRIZ POLICÓRICA")
cat("\n------------------------------------------------------------")

# Factor 1
poly_f1 <- psych::polychoric(df_items[, f1_items])$rho
alpha_ord_f1 <- psych::alpha(poly_f1)$total$raw_alpha
omega_poly_f1 <- tryCatch({
  psych::omega(poly_f1, nfactors = 1, plot = FALSE, title = "Omega F1")$omega.tot
}, error = function(e) NA)

# Factor 2
poly_f2 <- psych::polychoric(df_items[, f2_items])$rho
alpha_ord_f2 <- psych::alpha(poly_f2)$total$raw_alpha
omega_poly_f2 <- tryCatch({
  psych::omega(poly_f2, nfactors = 1, plot = FALSE, title = "Omega F2")$omega.tot
}, error = function(e) NA)

cat("\n\nFactor 1:")
cat("\n  Alfa ordinal:", round(alpha_ord_f1, 3))
cat("\n  Omega (policórico):", round(omega_poly_f1, 3))

cat("\n\nFactor 2:")
cat("\n  Alfa ordinal:", round(alpha_ord_f2, 3))
cat("\n  Omega (policórico):", round(omega_poly_f2, 3))

# Comparación
cat("\n\nComparación Alfa ordinal vs Omega policórico:")
if(!is.na(omega_poly_f1) && !is.na(omega_poly_f2)) {
  diff_f1 <- omega_poly_f1 - alpha_ord_f1
  diff_f2 <- omega_poly_f2 - alpha_ord_f2
  cat("\n  Factor 1: diferencia (Omega - Alfa) =", round(diff_f1, 3))
  cat("\n  Factor 2: diferencia (Omega - Alfa) =", round(diff_f2, 3))
  if(abs(diff_f1) < 0.03 && abs(diff_f2) < 0.03) {
    cat("\n  → Los coeficientes son muy similares; los ítems pueden considerarse esencialmente tau-equivalentes.")
  } else {
    cat("\n  → Las diferencias sugieren cierta heterogeneidad en las cargas factoriales (Omega > Alfa indica que el modelo factorial es más adecuado).")
  }
}

# ----------------------------------------------------------------------
# Omega del modelo (basado en reliability, aunque deprecado)
# ----------------------------------------------------------------------
cat("\n\nOmega (basado en el modelo completo):")
omega_intento <- tryCatch({
  semTools::reliability(fit_best)
}, error = function(e) {
  message("\n⚠️ Error al calcular omega: ", e$message)
  return(NULL)
})

if(!is.null(omega_intento) && is.matrix(omega_intento)) {
  if("omega" %in% rownames(omega_intento)) {
    omega_vals <- omega_intento["omega", ]
    cat("\n  Factor1: ", round(omega_vals[1], 3))
    cat("\n  Factor2: ", round(omega_vals[2], 3))
    cat("\n  (Nota: En ESEM, estos valores pueden ser más bajos que la CR de subescalas, ya que incluyen todas las cargas cruzadas.)")
  } else {
    cat("\n  No se encontró la fila 'omega' en la matriz de reliability.")
  }
} else {
  cat("\n  No se pudo calcular omega. Se usará CR para cada factor.")
}

# ----------------------------------------------------------------------
# CR y AVE para cada factor (solo cargas principales)
# ----------------------------------------------------------------------
if(!is.null(fit_best@Options$rotation)) {
  cargas_f1 <- asignacion$carga_principal[asignacion$factor == unique(cargas$lhs)[1]]
  cargas_f2 <- asignacion$carga_principal[asignacion$factor == unique(cargas$lhs)[2]]
} else {
  cargas_f1 <- cargas$est.std[cargas$lhs == factores[1]]
  cargas_f2 <- cargas$est.std[cargas$lhs == factores[2]]
}

CR <- function(load) (sum(load))^2 / ((sum(load))^2 + sum(1 - load^2))
AVE <- function(load) mean(load^2)

cr_f1 <- CR(cargas_f1)
cr_f2 <- CR(cargas_f2)
ave_f1 <- AVE(cargas_f1)
ave_f2 <- AVE(cargas_f2)

cat("\n\nFiabilidad compuesta (CR) basada en cargas principales:")
cat("\n  Factor1: ", round(cr_f1, 3))
cat("\n  Factor2: ", round(cr_f2, 3))

cat("\n\nVarianza extraída media (AVE) basada en cargas principales:")
cat("\n  Factor1: ", round(ave_f1, 3), ifelse(ave_f1 >= .50, " ✅ adecuada", " ⚠ baja"))
cat("\n  Factor2: ", round(ave_f2, 3), ifelse(ave_f2 >= .50, " ✅ adecuada", " ⚠ baja"))

# ----------------------------------------------------------------------
# Tabla resumen de fiabilidad
# ----------------------------------------------------------------------
tabla_fiabilidad <- data.frame(
  Factor = c("Factor 1", "Factor 2"),
  Items = c(paste(f1_items, collapse = ", "), paste(f2_items, collapse = ", ")),
  Alfa_Cronbach = round(c(alpha_f1$total$raw_alpha, alpha_f2$total$raw_alpha), 3),
  Alfa_ordinal = round(c(alpha_ord_f1, alpha_ord_f2), 3),
  Omega_poly = round(c(omega_poly_f1, omega_poly_f2), 3),
  CR = round(c(cr_f1, cr_f2), 3),
  AVE = round(c(ave_f1, ave_f2), 3),
  AVE_eval = c(ifelse(ave_f1 >= 0.5, "Adecuada", "Baja"),
               ifelse(ave_f2 >= 0.5, "Adecuada", "Baja"))
)

cat("\n\n====================================================================\n")
cat("TABLA RESUMEN DE FIABILIDAD\n")
cat("====================================================================\n")
print(tabla_fiabilidad, row.names = FALSE)

# Guardar tabla
write.csv(tabla_fiabilidad, "resultados/Tabla_Fiabilidad.csv", row.names = FALSE)
cat("\nTabla guardada en 'resultados/Tabla_Fiabilidad.csv'\n")
cat("\n====================================================================\n")

# =====================================================================
# 7. VALIDEZ DE CONSTRUCTO Y DISCRIMINANTE (CORREGIDO)
# =====================================================================
cat("\n====================================================================\n")
cat("7. VALIDEZ DE CONSTRUCTO Y DISCRIMINANTE\n")
cat("====================================================================\n")

# Extraer nombres de factores del modelo
factores <- lavNames(fit_best, "lv")
cat("Factores del modelo:", paste(factores, collapse = ", "), "\n")

# Correlación entre factores
cov_lv <- tryCatch(lavInspect(fit_best, "cor.lv"), error = function(e) NULL)
if(!is.null(cov_lv) && nrow(cov_lv) >= 2 && ncol(cov_lv) >= 2) {
  correlacion_factores <- cov_lv[1, 2]
  cat("\nCorrelación entre factores (", factores[1], " y ", factores[2], "): ", 
      round(correlacion_factores, 3), sep = "")
} else {
  correlacion_factores <- NA
  cat("\nNo se pudo obtener la correlación entre factores.")
}

# Criterio Fornell-Larcker (usando AVE calculado previamente)
sqrt_ave_f1 <- sqrt(ave_f1)
sqrt_ave_f2 <- sqrt(ave_f2)
cat("\n√AVE Factor1 (", factores[1], "): ", round(sqrt_ave_f1, 3), sep = "")
cat("\n√AVE Factor2 (", factores[2], "): ", round(sqrt_ave_f2, 3), sep = "")
if(!is.na(correlacion_factores)) {
  if(sqrt_ave_f1 > abs(correlacion_factores) && sqrt_ave_f2 > abs(correlacion_factores)) {
    cat("\n✅ Criterio Fornell-Larcker cumplido (validez discriminante adecuada)")
  } else {
    cat("\n⚠️ Criterio Fornell-Larcker NO cumplido")
  }
} else {
  cat("\n⚠️ No se puede evaluar Fornell-Larcker por falta de correlación.")
}

# HTMT aproximado (basado en CR)
if(!is.na(correlacion_factores) && cr_f1 > 0 && cr_f2 > 0) {
  htmt_aprox <- correlacion_factores / sqrt(cr_f1 * cr_f2)
  cat("\nHTMT aproximado:", round(htmt_aprox, 3))
  if(htmt_aprox < 0.85) cat(" (buena discriminación)")
  else if(htmt_aprox < 0.90) cat(" (aceptable)")
  else cat(" (problema)")
}

cat("\n====================================================================\n")

# =====================================================================
# 7.2. MODELOS JERÁRQUICOS Y EVALUACIÓN DE UNIDIMENSIONALIDAD
# =====================================================================
cat("\n====================================================================\n")
cat("8. MODELOS JERÁRQUICOS Y UNIDIMENSIONALIDAD\n")
cat("====================================================================\n")

# Usamos los 9 ítems finales (sin EROS7) para todos los modelos
datos_ord <- df_items[, items_final]

# Modelo bifactor: un factor general (G) y dos factores específicos (F1, F2)
# Los ítems cargan en G y en su factor específico correspondiente.
# F1: EROS1,3,4,8,10 ; F2: EROS2,5,6,9
modelo_bifactor <- '
  G =~ EROS1 + EROS2 + EROS3 + EROS4 + EROS5 + EROS6 + EROS8 + EROS9 + EROS10
  F1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  F2 =~ EROS2 + EROS5 + EROS6 + EROS9
  # Ortogonalidad: factores específicos no correlacionados con G ni entre sí
  G ~~ 0*F1
  G ~~ 0*F2
  F1 ~~ 0*F2
'

# Modelo de segundo orden: un factor G que predice F1 y F2
modelo_segundo <- '
  F1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  F2 =~ EROS2 + EROS5 + EROS6 + EROS9
  G =~ F1 + F2
'

# Ajustar modelos
cat("\nAjustando modelo bifactor...\n")
fit_bifactor <- cfa(modelo_bifactor, data = datos_ord, ordered = items_final,
                    estimator = "WLSMV", std.lv = TRUE)

cat("Ajustando modelo de segundo orden...\n")
fit_segundo <- cfa(modelo_segundo, data = datos_ord, ordered = items_final,
                   estimator = "WLSMV", std.lv = TRUE)

# Extraer índices de ajuste
ind_bifactor <- extraer_fit(fit_bifactor)
ind_segundo <- extraer_fit(fit_segundo)

# Tabla comparativa con modelos anteriores (ESEM y final)
tabla_jerarquicos <- data.frame(
  Modelo = c("ESEM (2 factores)", "Bifactor", "Segundo orden"),
  CFI = round(c(ind_esem["cfi"], ind_bifactor["cfi"], ind_segundo["cfi"]), 3),
  TLI = round(c(ind_esem["tli"], ind_bifactor["tli"], ind_segundo["tli"]), 3),
  RMSEA = round(c(ind_esem["rmsea"], ind_bifactor["rmsea"], ind_segundo["rmsea"]), 3),
  SRMR = round(c(ind_esem["srmr"], ind_bifactor["srmr"], ind_segundo["srmr"]), 3)
)
cat("\nComparación de modelos jerárquicos:\n")
print(tabla_jerarquicos)

# Si el bifactor converge, calcular omega jerárquico y ECV
if(!is.null(fit_bifactor) && lavInspect(fit_bifactor, "converged")) {
  cat("\n--- Estadísticos del modelo bifactor ---\n")
  
  # Cargas estandarizadas
  cargas_bif <- standardizedSolution(fit_bifactor)
  cargas_bif <- cargas_bif[cargas_bif$op == "=~", c("lhs", "rhs", "est.std")]
  
  # Separar cargas del factor general y específicos
  cargas_G <- cargas_bif[cargas_bif$lhs == "G", "est.std"]
  cargas_F1 <- cargas_bif[cargas_bif$lhs == "F1", "est.std"]
  cargas_F2 <- cargas_bif[cargas_bif$lhs == "F2", "est.std"]
  
  # Omega total (confiabilidad del constructo general + específicos)
  # Usamos la fórmula: omega_total = (sum(cargas_G))^2 / (sum(cargas_G)^2 + sum(1 - comunalidad))
  # comunalidad = carga_G^2 + carga_especifica^2 (si el modelo es ortogonal)
  comunalidades <- cargas_G^2 + c(cargas_F1, cargas_F2)^2  # ordenar correctamente
  # Nota: el orden de los ítems en cargas_G y específicos debe coincidir.
  # Para simplificar, calculamos omega_h (jerárquico) y omega_total con semTools
  omega_bif <- tryCatch(semTools::compRelSEM(fit_bifactor), error = function(e) NULL)
  if(!is.null(omega_bif)) {
    cat("\nOmega total (bifactor):", round(omega_bif["G"], 3))
    cat("\nOmega jerárquico (omega_h):", round(omega_bif["G"], 3))  # en bifactor, omega_h = omega del factor general
    # Nota: compRelSEM da el omega para cada constructo, en bifactor el del factor general es omega_h
  }
  
  # ECV (explained common variance): proporción de varianza común debida al factor general
  # ECV = sum(cargas_G^2) / (sum(cargas_G^2) + sum(cargas_especificas^2))
  sum_cuad_G <- sum(cargas_G^2)
  sum_cuad_esp <- sum(cargas_F1^2) + sum(cargas_F2^2)
  ECV <- sum_cuad_G / (sum_cuad_G + sum_cuad_esp)
  cat("\nECV (proporción de varianza común explicada por G):", round(ECV, 3))
  
  # Interpretación: ECV > 0.80 sugiere unidimensionalidad esencial
  if(ECV > 0.80) cat(" → La escala puede considerarse esencialmente unidimensional.")
  else if(ECV > 0.70) cat(" → Aceptable, pero los factores específicos aportan varianza.")
  else cat(" → Los factores específicos son relevantes; no es unidimensional.")
  
  # Mostrar cargas cruzadas (ya las tenemos en el ESEM)
  cat("\n\n--- Cargas del factor general (bifactor) ---\n")
  print(round(cargas_G, 3))
}

# Evaluar unidimensionalidad con el índice de McDonald (ratio primer/segundo autovalor)
# Usamos la matriz policórica de los 9 ítems
poly_corr_9 <- polychoric(datos_ord)$rho
ev_9 <- eigen(poly_corr_9)$values
ratio_1_2 <- ev_9[1] / ev_9[2]
cat("\n\n--- Índices de unidimensionalidad ---")
cat("\nPrimer autovalor:", round(ev_9[1], 3))
cat("\nSegundo autovalor:", round(ev_9[2], 3))
cat("\nRatio 1er/2do autovalor:", round(ratio_1_2, 3))
if(ratio_1_2 > 3) {
  cat(" → Fuerte evidencia de unidimensionalidad")
} else if(ratio_1_2 > 2) {
  cat(" → Evidencia moderada")
} else {
  cat(" → Estructura multidimensional")
}
cat("\n====================================================================\n")

# =====================================================================
# 7.3 ANÁLISIS DETALLADO POR FACTOR Y MEJORA DEL FACTOR 2
# =====================================================================
cat("\n====================================================================\n")
cat("7.3 ANÁLISIS DETALLADO POR FACTOR\n")
cat("====================================================================\n")

# Usamos los 9 ítems finales (sin EROS7)
datos_factor <- df_items[, items_final]

# Definir factores según el ESEM
f1_items <- c("EROS1", "EROS3", "EROS4", "EROS8", "EROS10")
f2_items <- c("EROS2", "EROS5", "EROS6", "EROS9")

# ---------- Factor 1 ----------
cat("\n========================================\n")
cat("FACTOR 1 (Reforzadores sociales/ambientales)\n")
cat("Ítems:", paste(f1_items, collapse = ", "), "\n")
cat("========================================\n")

datos_f1 <- datos_factor[, f1_items]

# Descriptivos
describe_f1 <- psych::describe(datos_f1)
print(describe_f1)

# Matriz de correlaciones policóricas
poly_f1 <- polychoric(datos_f1)$rho
cat("\nCorrelaciones policóricas entre ítems del Factor 1:\n")
print(round(poly_f1, 3))

# Alfa y omega para el Factor 1
alpha_f1_detail <- psych::alpha(datos_f1, check.keys = TRUE)
cat("\nAlfa de Cronbach (Factor 1):", round(alpha_f1_detail$total$raw_alpha, 3))
cat("\nAlfa estandarizado:", round(alpha_f1_detail$total$std.alpha, 3))

# Omega basado en matriz policórica (un factor)
omega_f1 <- tryCatch({
  psych::omega(poly_f1, nfactors = 1, plot = FALSE, title = "Omega F1")$omega.tot
}, error = function(e) NA)
cat("\nOmega (policórico, 1 factor):", round(omega_f1, 3))

# Estadísticos ítem-total dentro del factor
item_total_f1 <- sapply(seq_along(f1_items), function(i) {
  total_sin_i <- rowSums(datos_f1[, -i])
  cor(datos_f1[, i], total_sin_i, use = "complete.obs")
})
names(item_total_f1) <- f1_items
cat("\nCorrelación ítem-total corregida (Factor 1):\n")
print(round(item_total_f1, 3))

# Alfa si se elimina cada ítem
alpha_drop_f1 <- alpha_f1_detail$alpha.drop$raw_alpha
names(alpha_drop_f1) <- f1_items
cat("\nAlfa si se elimina el ítem (Factor 1):\n")
print(round(alpha_drop_f1, 3))

# Identificar ítems con r < 0.30
problemas_f1 <- f1_items[item_total_f1 < 0.30]
if(length(problemas_f1) > 0) {
  cat("\n⚠️ Ítems con r < 0.30 en Factor 1:", paste(problemas_f1, collapse = ", "), "\n")
} else {
  cat("\n✅ Todos los ítems del Factor 1 tienen r ≥ 0.30\n")
}

# ---------- Factor 2 ----------
cat("\n\n========================================\n")
cat("FACTOR 2 (Reforzadores de evitación / negativos)\n")
cat("Ítems:", paste(f2_items, collapse = ", "), "\n")
cat("========================================\n")

datos_f2 <- datos_factor[, f2_items]

# Descriptivos
describe_f2 <- psych::describe(datos_f2)
print(describe_f2)

# Matriz de correlaciones policóricas
poly_f2 <- polychoric(datos_f2)$rho
cat("\nCorrelaciones policóricas entre ítems del Factor 2:\n")
print(round(poly_f2, 3))

# Alfa y omega para el Factor 2
alpha_f2_detail <- psych::alpha(datos_f2, check.keys = TRUE)
cat("\nAlfa de Cronbach (Factor 2):", round(alpha_f2_detail$total$raw_alpha, 3))
cat("\nAlfa estandarizado:", round(alpha_f2_detail$total$std.alpha, 3))

# Omega basado en matriz policórica (un factor)
omega_f2 <- tryCatch({
  psych::omega(poly_f2, nfactors = 1, plot = FALSE, title = "Omega F2")$omega.tot
}, error = function(e) NA)
cat("\nOmega (policórico, 1 factor):", round(omega_f2, 3))

# Estadísticos ítem-total dentro del factor
item_total_f2 <- sapply(seq_along(f2_items), function(i) {
  total_sin_i <- rowSums(datos_f2[, -i])
  cor(datos_f2[, i], total_sin_i, use = "complete.obs")
})
names(item_total_f2) <- f2_items
cat("\nCorrelación ítem-total corregida (Factor 2):\n")
print(round(item_total_f2, 3))

# Alfa si se elimina cada ítem
alpha_drop_f2 <- alpha_f2_detail$alpha.drop$raw_alpha
names(alpha_drop_f2) <- f2_items
cat("\nAlfa si se elimina el ítem (Factor 2):\n")
print(round(alpha_drop_f2, 3))

# Identificar ítems con r < 0.30
problemas_f2 <- f2_items[item_total_f2 < 0.30]
if(length(problemas_f2) > 0) {
  cat("\n⚠️ Ítems con r < 0.30 en Factor 2:", paste(problemas_f2, collapse = ", "), "\n")
} else {
  cat("\n✅ Todos los ítems del Factor 2 tienen r ≥ 0.30\n")
}

# ---------- Análisis de cargas en ESEM para ver cruces ----------
cat("\n\n========================================\n")
cat("CARGAS FACTORIALES EN EL MODELO ESEM\n")
cat("========================================\n")

# Extraer cargas estandarizadas del ESEM (ya tenemos `cargas_esem` si se generó antes)
# Si no, la obtenemos de fit_esem
if(!exists("cargas_esem")) {
  if(exists("fit_esem") && !is.null(fit_esem)) {
    cargas_esem <- standardizedSolution(fit_esem)
    cargas_esem <- cargas_esem[cargas_esem$op == "=~", c("lhs", "rhs", "est.std")]
    cargas_esem$est.std <- round(cargas_esem$est.std, 3)
  } else {
    cat("No se encontró el modelo ESEM. Usando cargas del modelo final.\n")
    cargas_esem <- standardizedSolution(fit_final)
    cargas_esem <- cargas_esem[cargas_esem$op == "=~", c("lhs", "rhs", "est.std")]
    cargas_esem$est.std <- round(cargas_esem$est.std, 3)
  }
}

print(cargas_esem)

# Identificar ítems con cargas cruzadas > 0.30 (en el otro factor)
cargas_cruzadas <- cargas_esem %>%
  group_by(rhs) %>%
  filter(n() > 1) %>%  # ítems que cargan en más de un factor
  mutate(abs_carga = abs(est.std)) %>%
  filter(abs_carga > 0.30)

if(nrow(cargas_cruzadas) > 0) {
  cat("\n⚠️ Ítems con cargas cruzadas > 0.30 en ESEM:\n")
  print(cargas_cruzadas)
} else {
  cat("\n✅ No hay cargas cruzadas > 0.30 en ESEM.\n")
}

# ---------- Recomendaciones para mejorar Factor 2 ----------
cat("\n\n========================================\n")
cat("RECOMENDACIONES PARA MEJORAR EL FACTOR 2\n")
cat("========================================\n")

cat("\nEl Factor 2 tiene un alfa de", round(alpha_f2_detail$total$raw_alpha, 3), 
    ", que es inferior al mínimo recomendado (0.70).\n")

# Ver si algún ítem mejora el alfa si se elimina
mejora_f2 <- alpha_drop_f2 > alpha_f2_detail$total$raw_alpha
if(any(mejora_f2)) {
  items_mejora <- f2_items[mejora_f2]
  cat("\nLos siguientes ítems, si se eliminan, aumentarían el alfa:\n")
  for(i in seq_along(items_mejora)) {
    cat("  -", items_mejora[i], "(nuevo alfa =", round(alpha_drop_f2[items_mejora[i]], 3), ")\n")
  }
} else {
  cat("\nNingún ítem mejora el alfa si se elimina.\n")
}

# Recomendaciones según correlaciones
cat("\nRecomendaciones específicas:\n")
for(item in f2_items) {
  r_item <- item_total_f2[item]
  if(r_item < 0.30) {
    cat("  -", item, ": correlación ítem-total muy baja (", round(r_item, 3), 
        "). Considerar reformular o eliminar.\n")
  } else if(r_item < 0.40) {
    cat("  -", item, ": correlación ítem-total moderada-baja (", round(r_item, 3), 
        "). Revisar redacción.\n")
  } else {
    cat("  -", item, ": correlación ítem-total aceptable (", round(r_item, 3), ").\n")
  }
}

cat("\nSugerencia: El Factor 2 necesita más ítems (al menos 5-6) para mejorar su consistencia interna.\n")
cat("También se sugiere revisar la redacción de EROS5 y EROS6, que tienen las cargas más bajas.\n")

# ---------- Comparación de fiabilidad entre factores ----------
cat("\n\n========================================\n")
cat("COMPARACIÓN DE FIABILIDAD ENTRE FACTORES\n")
cat("========================================\n")

tabla_factores_detalle <- data.frame(
  Factor = c("Factor 1", "Factor 2"),
  N_items = c(length(f1_items), length(f2_items)),
  Alfa = round(c(alpha_f1_detail$total$raw_alpha, alpha_f2_detail$total$raw_alpha), 3),
  Omega_poly = round(c(omega_f1, omega_f2), 3),
  Media_ritem = round(c(mean(item_total_f1), mean(item_total_f2)), 3),
  Min_ritem = round(c(min(item_total_f1), min(item_total_f2)), 3)
)
print(tabla_factores_detalle)

cat("\nEl Factor 1 muestra una fiabilidad adecuada (>0.80).")
cat("\nEl Factor 2 requiere atención y posible ampliación.\n")

# ---------- Omega total de la escala completa ----------
cat("\n\n========================================\n")
cat("OMEGA TOTAL DE LA ESCALA COMPLETA (9 ítems)\n")
cat("========================================\n")

# Omega basado en matriz policórica de los 9 ítems
omega_total_poly <- tryCatch({
  psych::omega(poly_corr_9, nfactors = 1, plot = FALSE, title = "Omega total")$omega.tot
}, error = function(e) NA)
cat("\nOmega total (policórico, 1 factor):", round(omega_total_poly, 3))

# Omega del modelo ESEM o CFA (si se puede obtener)
if(exists("fit_best") && !is.null(fit_best)) {
  omega_mod <- tryCatch({
    semTools::compRelSEM(fit_best)
  }, error = function(e) NULL)
  if(!is.null(omega_mod) && is.numeric(omega_mod)) {
    cat("\nOmega del modelo (ESEM/CFA):", round(omega_mod[1], 3), "(para el primer factor)")
    # En ESEM, puede dar un vector; mostramos el primero que suele ser el general
  }
}

cat("\n====================================================================\n")

# =====================================================================
# 7.4. ANÁLISIS DE SENSIBILIDAD: INVERSIÓN DE ÍTEMS (REVERSE SCORING)
# =====================================================================
cat("\n====================================================================\n")
cat("7.4. ANÁLISIS DE SENSIBILIDAD: INVERSIÓN DE ÍTEMS\n")
cat("====================================================================\n")

# ------------------------------------------------------------
# PASO 1: Definir los ítems que se invertirán
# ------------------------------------------------------------
# Opción A (recomendada para probar): Invertir los ítems del Factor 2
items_reverse <- c("EROS2", "EROS5", "EROS6", "EROS9")

# Opción B: Invertir solo EROS6 (por su carga cruzada negativa)
# items_reverse <- c("EROS6")

# Opción C: Invertir TODOS los ítems (para ver si la escala está totalmente invertida)
# items_reverse <- c("EROS1", "EROS2", "EROS3", "EROS4", "EROS5", "EROS6", "EROS8", "EROS9", "EROS10")

# Opción D: Invertir EROS7 (aunque ya eliminado, solo para demostración)
# items_reverse <- c("EROS7")

cat("\n📌 Ítems seleccionados para invertir:", paste(items_reverse, collapse = ", "), "\n")
cat("   (Escala original: 0 = Nada, 4 = Mucho. Inversión: nuevo = 4 - original)\n")

# ------------------------------------------------------------
# PASO 2: Crear copia de los datos y aplicar inversión
# ------------------------------------------------------------
# Usamos los 9 ítems finales (sin EROS7)
df_rev <- df_items[, items_final]

# Aplicar reverse scoring (4 - valor original)
for(item in items_reverse) {
  if(item %in% names(df_rev)) {
    df_rev[[item]] <- 4 - df_rev[[item]]
    cat("  ✓", item, "invertido\n")
  } else {
    cat("  ✗", item, "NO encontrado en los datos\n")
  }
}

# ------------------------------------------------------------
# PASO 3: Calcular fiabilidad con los ítems invertidos
# ------------------------------------------------------------
cat("\n--- Cálculo de fiabilidad con inversión ---\n")

# 3.1 Escala total (9 ítems)
alpha_total_rev <- psych::alpha(df_rev, check.keys = FALSE)$total$raw_alpha
poly_corr_rev <- polychoric(df_rev)$rho
omega_total_rev <- tryCatch(
  psych::omega(poly_corr_rev, nfactors = 1, plot = FALSE, title = "Omega total rev")$omega.tot,
  error = function(e) NA
)
cat("  Alfa total (invertida):", round(alpha_total_rev, 3))
cat("\n  Omega total (invertida):", round(omega_total_rev, 3))

# 3.2 Factor 1 (si se invirtieron ítems de este factor, se verá afectado)
datos_f1_rev <- df_rev[, f1_items]
alpha_f1_rev <- psych::alpha(datos_f1_rev, check.keys = FALSE)$total$raw_alpha
poly_f1_rev <- polychoric(datos_f1_rev)$rho
omega_f1_rev <- tryCatch(
  psych::omega(poly_f1_rev, nfactors = 1, plot = FALSE, title = "Omega F1 rev")$omega.tot,
  error = function(e) NA
)
cat("\n  Alfa Factor1 (invertida):", round(alpha_f1_rev, 3))
cat("\n  Omega Factor1 (invertida):", round(omega_f1_rev, 3))

# 3.3 Factor 2
datos_f2_rev <- df_rev[, f2_items]
alpha_f2_rev <- psych::alpha(datos_f2_rev, check.keys = FALSE)$total$raw_alpha
poly_f2_rev <- polychoric(datos_f2_rev)$rho
omega_f2_rev <- tryCatch(
  psych::omega(poly_f2_rev, nfactors = 1, plot = FALSE, title = "Omega F2 rev")$omega.tot,
  error = function(e) NA
)
cat("\n  Alfa Factor2 (invertida):", round(alpha_f2_rev, 3))
cat("\n  Omega Factor2 (invertida):", round(omega_f2_rev, 3))

# ------------------------------------------------------------
# PASO 4: Tabla comparativa de fiabilidad (Original vs Invertida)
# ------------------------------------------------------------
tabla_rev <- data.frame(
  Medida = c("Escala Total (9 ítems)", "Factor 1", "Factor 2"),
  Alfa_original = round(c(alpha_total$total$raw_alpha, alpha_f1_detail$total$raw_alpha, alpha_f2_detail$total$raw_alpha), 3),
  Alfa_invertida = round(c(alpha_total_rev, alpha_f1_rev, alpha_f2_rev), 3),
  Diferencia_Alfa = round(c(alpha_total_rev - alpha_total$total$raw_alpha, 
                            alpha_f1_rev - alpha_f1_detail$total$raw_alpha,
                            alpha_f2_rev - alpha_f2_detail$total$raw_alpha), 3),
  Omega_original = round(c(omega_total_poly, omega_f1, omega_f2), 3),
  Omega_invertida = round(c(omega_total_rev, omega_f1_rev, omega_f2_rev), 3),
  Diferencia_Omega = round(c(omega_total_rev - omega_total_poly,
                             omega_f1_rev - omega_f1,
                             omega_f2_rev - omega_f2), 3)
)

cat("\n\n========================================\n")
cat("COMPARACIÓN DE FIABILIDAD (ORIGINAL VS INVERTIDA)\n")
cat("========================================\n")
print(tabla_rev)

# ------------------------------------------------------------
# PASO 5: Análisis detallado de correlaciones ítem-total en Factor 2
# ------------------------------------------------------------
cat("\n\n--- Cambio en correlaciones ítem-total (Factor 2) ---\n")

# Recalcular para Factor 2 con inversión
item_total_f2_rev <- sapply(seq_along(f2_items), function(i) {
  total_sin_i <- rowSums(datos_f2_rev[, -i])
  cor(datos_f2_rev[, i], total_sin_i, use = "complete.obs")
})
names(item_total_f2_rev) <- f2_items

df_cor_f2_rev <- data.frame(
  Item = f2_items,
  r_original = round(item_total_f2, 3),
  r_invertida = round(item_total_f2_rev, 3),
  Cambio = round(item_total_f2_rev - item_total_f2, 3)
)
print(df_cor_f2_rev)

# ------------------------------------------------------------
# PASO 6: Interpretación automática y recomendación
# ------------------------------------------------------------
cat("\n\n========================================\n")
cat("INTERPRETACIÓN DE RESULTADOS\n")
cat("========================================\n")

# Determinar si la inversión mejora el alfa total
mejora_total <- tabla_rev$Alfa_invertida[1] > tabla_rev$Alfa_original[1]
mejora_f2 <- tabla_rev$Alfa_invertida[3] > tabla_rev$Alfa_original[3]

if(mejora_total || mejora_f2) {
  cat("\n⚠️ LA INVERSIÓN DE ÍTEMS MEJORA LA FIABILIDAD EN ALGUNA MEDIDA:\n")
  if(mejora_total) {
    cat("  - Escala Total: +", round(tabla_rev$Diferencia_Alfa[1], 3), " en Alfa\n")
  }
  if(mejora_f2) {
    cat("  - Factor 2: +", round(tabla_rev$Diferencia_Alfa[3], 3), " en Alfa\n")
  }
  cat("\n➡️ Esto sugiere que los ítems invertidos podrían estar redactados en sentido negativo.\n")
  cat("   Se recomienda invertir esos ítems en la puntuación final de la escala.\n")
  
  # Identificar qué ítems mejoran su correlación
  items_mejora <- df_cor_f2_rev$Item[df_cor_f2_rev$Cambio > 0]
  if(length(items_mejora) > 0) {
    cat("\n   Ítems que mejoran su correlación ítem-total al invertirse:\n")
    for(item in items_mejora) {
      idx <- which(df_cor_f2_rev$Item == item)
      cat("     -", item, "(r original:", df_cor_f2_rev$r_original[idx], 
          "→ r invertida:", df_cor_f2_rev$r_invertida[idx], ")\n")
    }
  }
  
} else {
  cat("\n✅ LA INVERSIÓN DE ÍTEMS NO MEJORA LA FIABILIDAD.\n")
  cat("   La escala mantiene o reduce su consistencia interna con los ítems invertidos.\n")
  cat("   ➡️ Esto confirma que los ítems están redactados en el sentido correcto.\n")
  cat("   ➡️ NO es necesario invertir estos ítems en la puntuación final.\n")
}

# Si la diferencia es muy pequeña (< 0.02), añadir matiz
if(abs(tabla_rev$Diferencia_Alfa[1]) < 0.02 && !mejora_total) {
  cat("\n   (La diferencia es mínima, la inversión no afecta sustancialmente la fiabilidad.)\n")
}

# Comentario sobre el Factor 2
cat("\n📌 Nota sobre el Factor 2:\n")
if(alpha_f2_rev > alpha_f2_detail$total$raw_alpha) {
  cat("   La inversión de los ítems del Factor 2 aumenta su alfa de", 
      round(alpha_f2_detail$total$raw_alpha, 3), "a", round(alpha_f2_rev, 3), ".\n")
  cat("   Si este aumento es > 0.05, considera seriamente invertir esos ítems.\n")
} else {
  cat("   La inversión de los ítems del Factor 2 NO mejora su alfa (", 
      round(alpha_f2_detail$total$raw_alpha, 3), "→", round(alpha_f2_rev, 3), ").\n")
  cat("   El problema del Factor 2 no es de dirección, sino de número y/o calidad de ítems.\n")
}

cat("\n====================================================================\n")

# =====================================================================
# 7.5 PRUEBA DE ESTRUCTURA DE 3 FACTORES (CON 9 ÍTEMS)
# =====================================================================
cat("\n====================================================================\n")
cat("8.1. PRUEBA DE ESTRUCTURA DE 3 FACTORES\n")
cat("====================================================================\n")

# Usamos los 9 ítems finales
datos_3f <- df_items[, items_final]

# --------------------------------------------
# PASO 1: AFE con 3 factores (para guiar el CFA)
# --------------------------------------------
cat("\n--- AFE con 3 factores (rotación oblimin) ---\n")
poly_corr_9 <- polychoric(datos_3f)$rho
efa_3_9 <- fa(poly_corr_9, nfactors = 3, fm = "ml", rotate = "oblimin", n.obs = nrow(datos_3f))

# Mostrar cargas (ocultando las < 0.30)
cargas_3 <- as.data.frame(unclass(efa_3_9$loadings))
cargas_3[abs(cargas_3) < 0.30] <- NA
print(round(cargas_3, 3))

cat("\nVarianza explicada por cada factor:\n")
print(round(efa_3_9$Vaccounted, 3))

# --------------------------------------------
# PASO 2: Asignar cada ítem al factor con mayor carga (valor absoluto)
# --------------------------------------------
asignacion_3 <- data.frame(
  Item = items_final,
  Factor = apply(cargas_3, 1, function(x) colnames(cargas_3)[which.max(abs(x))]),
  Carga = apply(cargas_3, 1, function(x) max(abs(x), na.rm = TRUE))
)
cat("\nAsignación de ítems a factores (carga principal):\n")
print(asignacion_3)

# Ver cuántos ítems tiene cada factor
n_items_f3 <- table(asignacion_3$Factor)
cat("\nNúmero de ítems por factor:\n")
print(n_items_f3)

# --------------------------------------------
# PASO 3: Construir modelo CFA de 3 factores
# --------------------------------------------
# Crear fórmula dinámicamente
f1_items_3 <- asignacion_3$Item[asignacion_3$Factor == "ML1"]
f2_items_3 <- asignacion_3$Item[asignacion_3$Factor == "ML2"]
f3_items_3 <- asignacion_3$Item[asignacion_3$Factor == "ML3"]

# Solo construir si todos los factores tienen al menos 2 ítems (ideal 3+)
if(any(c(length(f1_items_3), length(f2_items_3), length(f3_items_3)) < 2)) {
  cat("\n⚠️ ALERTA: Algún factor tiene menos de 2 ítems. El modelo podría no identificarse.\n")
}

modelo_3f <- paste0(
  "F1 =~ ", paste(f1_items_3, collapse = " + "), "\n",
  "F2 =~ ", paste(f2_items_3, collapse = " + "), "\n",
  "F3 =~ ", paste(f3_items_3, collapse = " + "), "\n",
  "F1 ~~ F2\nF1 ~~ F3\nF2 ~~ F3"
)
cat("\nModelo CFA de 3 factores:\n")
cat(modelo_3f)

# --------------------------------------------
# PASO 4: Ajustar CFA de 3 factores
# --------------------------------------------
cat("\n\nAjustando modelo CFA de 3 factores...\n")
fit_3f <- cfa(modelo_3f, data = datos_3f, ordered = items_final,
              estimator = "WLSMV", std.lv = TRUE)

# Si no converge, intentar con MLR
if(is.null(fit_3f) || !lavInspect(fit_3f, "converged")) {
  cat("⚠️ No convergió con WLSMV. Intentando con MLR...\n")
  fit_3f <- cfa(modelo_3f, data = datos_3f, estimator = "MLR", std.lv = TRUE)
}

if(!is.null(fit_3f) && lavInspect(fit_3f, "converged")) {
  cat("✅ Modelo de 3 factores convergió.\n")
  ind_3f <- extraer_fit(fit_3f)
} else {
  cat("❌ El modelo de 3 factores NO convergió.\n")
  ind_3f <- rep(NA, 9)
  names(ind_3f) <- c("chisq", "df", "pvalue", "cfi", "tli", "rmsea", "rmsea.ci.lower", "rmsea.ci.upper", "srmr")
}

# --------------------------------------------
# PASO 5: ESEM con 3 factores (opcional, si el CFA no converge)
# --------------------------------------------
cat("\nIntentando ESEM con 3 factores (rotación geomin)...\n")
modelo_esem_3 <- paste0(
  'efa("block1")*F1 + efa("block1")*F2 + efa("block1")*F3 =~ ',
  paste(items_final, collapse = " + ")
)

fit_esem_3 <- tryCatch(
  cfa(modelo_esem_3, data = datos_3f, ordered = items_final,
      estimator = "WLSMV", rotation = "geomin", std.lv = TRUE),
  error = function(e) {
    cat("⚠️ Error en ESEM 3:", e$message, "\n")
    return(NULL)
  }
)

if(!is.null(fit_esem_3) && lavInspect(fit_esem_3, "converged")) {
  cat("✅ ESEM de 3 factores convergió.\n")
  ind_esem_3 <- extraer_fit(fit_esem_3)
} else {
  cat("❌ ESEM de 3 factores NO convergió.\n")
  ind_esem_3 <- rep(NA, 9)
  names(ind_esem_3) <- c("chisq", "df", "pvalue", "cfi", "tli", "rmsea", "rmsea.ci.lower", "rmsea.ci.upper", "srmr")
}

# --------------------------------------------
# PASO 6: Comparación de todos los modelos
# --------------------------------------------
# Recuperar índices del mejor modelo 2F (ESEM o Final)
if(exists("ind_esem") && !is.na(ind_esem["cfi"])) {
  ind_2f_best <- ind_esem
  nombre_2f <- "ESEM 2F"
} else if(exists("ind_final") && !is.na(ind_final["cfi"])) {
  ind_2f_best <- ind_final
  nombre_2f <- "CFA 2F (final)"
} else {
  ind_2f_best <- rep(NA, 9)
  nombre_2f <- "2F (no disponible)"
}

tabla_3f <- data.frame(
  Modelo = c(nombre_2f, "CFA 3F", "ESEM 3F"),
  CFI = round(c(ind_2f_best["cfi"], ind_3f["cfi"], ind_esem_3["cfi"]), 3),
  TLI = round(c(ind_2f_best["tli"], ind_3f["tli"], ind_esem_3["tli"]), 3),
  RMSEA = round(c(ind_2f_best["rmsea"], ind_3f["rmsea"], ind_esem_3["rmsea"]), 3),
  SRMR = round(c(ind_2f_best["srmr"], ind_3f["srmr"], ind_esem_3["srmr"]), 3)
)

cat("\n\n========================================\n")
cat("COMPARACIÓN DE MODELOS: 2 FACTORES vs 3 FACTORES\n")
cat("========================================\n")
print(tabla_3f)

# --------------------------------------------
# PASO 7: Interpretación y recomendación
# --------------------------------------------
cat("\n\n========================================\n")
cat("INTERPRETACIÓN Y RECOMENDACIÓN\n")
cat("========================================\n")

if(!is.na(ind_3f["cfi"])) {
  if(ind_3f["cfi"] > ind_2f_best["cfi"] + 0.01) {
    cat("\n✅ El modelo de 3 factores mejora el CFI (", 
        round(ind_2f_best["cfi"], 3), " → ", round(ind_3f["cfi"], 3), ").\n")
    cat("   Sin embargo, revisa la interpretabilidad de los factores.\n")
  } else {
    cat("\n✅ El modelo de 2 factores es igual o mejor que el de 3 factores.\n")
    cat("   El CFI del 3F (", round(ind_3f["cfi"], 3), ") no supera al 2F (", 
        round(ind_2f_best["cfi"], 3), ").\n")
  }
}

# Comprobar número de ítems por factor
if(exists("n_items_f3")) {
  cat("\n📊 Distribución de ítems en el modelo 3F:\n")
  print(n_items_f3)
  if(any(n_items_f3 < 3)) {
    cat("\n⚠️ ALERTA: Un factor tiene menos de 3 ítems.\n")
    cat("   Esto dificulta la identificación del modelo y reduce la fiabilidad.\n")
    cat("   Se recomienda mantener la solución de 2 factores por parsimonia.\n")
  } else {
    cat("\n✅ Todos los factores tienen al menos 3 ítems.\n")
  }
}

cat("\n📌 Conclusión final:\n")
if(!is.na(ind_3f["cfi"]) && ind_3f["cfi"] > ind_2f_best["cfi"] + 0.01 && all(n_items_f3 >= 3)) {
  cat("   La solución de 3 factores es empíricamente superior y conceptualmente interpretable.\n")
  cat("   Puedes adoptarla, pero asegúrate de que los factores tengan sentido teórico.\n")
} else {
  cat("   La solución de 2 factores es más parsimoniosa y, en general, tiene un ajuste similar o mejor.\n")
  cat("   Se recomienda quedarse con el modelo de 2 factores para la escala EROS.\n")
}

cat("\n====================================================================\n")

# =====================================================================
# 7.5.2. ANÁLISIS DE CRUCES DE ÍTEMS EN ESEM 3F
# =====================================================================
cat("\n====================================================================\n")
cat("8.2. CARGAS CRUZADAS Y ESTRUCTURA DEL ESEM 3F\n")
cat("====================================================================\n")

# Extraer cargas estandarizadas del ESEM 3F
cargas_esem_3 <- standardizedSolution(fit_esem_3)
cargas_esem_3 <- cargas_esem_3[cargas_esem_3$op == "=~", c("lhs", "rhs", "est.std")]
cargas_esem_3$est.std <- round(cargas_esem_3$est.std, 3)

cat("\n--- Cargas factoriales ESEM 3F (todas) ---\n")
print(cargas_esem_3, row.names = FALSE)

# Identificar ítems con cargas cruzadas > 0.30
cargas_cruzadas_3 <- cargas_esem_3 %>%
  group_by(rhs) %>%
  filter(n() > 1) %>%
  mutate(abs_carga = abs(est.std)) %>%
  filter(abs_carga > 0.30)

if(nrow(cargas_cruzadas_3) > 0) {
  cat("\n⚠️ Ítems con cargas cruzadas > 0.30 en ESEM 3F:\n")
  print(cargas_cruzadas_3)
} else {
  cat("\n✅ No hay cargas cruzadas > 0.30 en ESEM 3F.\n")
}

# Ver la estructura de correlaciones entre factores
cov_lv_3 <- lavInspect(fit_esem_3, "cor.lv")
cat("\n--- Correlaciones entre factores (ESEM 3F) ---\n")
print(round(cov_lv_3, 3))

# Ver qué factores están más correlacionados
cat("\nInterpretación de las correlaciones:\n")
if(cov_lv_3[2,3] > 0.70) {
  cat("  ML2 y ML3 están fuertemente correlacionados (", round(cov_lv_3[2,3], 3), 
      "). Esto sugiere que miden un mismo constructo subyacente.\n")
} else {
  cat("  ML2 y ML3 tienen correlación moderada (", round(cov_lv_3[2,3], 3), ").\n")
}

# =====================================================================
# 7.5.3. PRUEBA DE MODELO DE SEGUNDO ORDEN (3 FACTORES)
# =====================================================================
cat("\n====================================================================\n")
cat("8.3. MODELO DE SEGUNDO ORDEN CON 3 FACTORES\n")
cat("====================================================================\n")

# Modelo de segundo orden
modelo_segundo_3 <- '
  F1 =~ EROS2 + EROS5 + EROS6 + EROS9
  F2 =~ EROS3 + EROS8
  F3 =~ EROS1 + EROS4 + EROS10
  G =~ F1 + F2 + F3
'

# Ajustar
fit_segundo_3 <- cfa(modelo_segundo_3, data = datos_3f, ordered = items_final,
                     estimator = "WLSMV", std.lv = TRUE)

# Verificar convergencia
if(!is.null(fit_segundo_3) && lavInspect(fit_segundo_3, "converged")) {
  cat("✅ Modelo de segundo orden convergió.\n")
  ind_segundo_3 <- extraer_fit(fit_segundo_3)
  
  # Mostrar índices
  cat("\nÍndices de ajuste del modelo de segundo orden:\n")
  print(round(ind_segundo_3, 3))
  
  # Ver cargas del segundo orden
  cat("\nCargas del factor G sobre los factores de primer orden:\n")
  cargas_g <- standardizedSolution(fit_segundo_3)
  cargas_g <- cargas_g[cargas_g$op == "=~" & cargas_g$lhs == "G", 
                       c("rhs", "est.std")]
  cargas_g$est.std <- round(cargas_g$est.std, 3)
  print(cargas_g)
  
  # Verificar Heywood cases (varianzas residuales negativas)
  residuos <- lavInspect(fit_segundo_3, "est")$psi
  diag_res <- diag(residuos)
  if(any(diag_res < 0)) {
    cat("\n⚠️ ALERTA: Varianzas residuales negativas detectadas (Heywood case):\n")
    print(round(diag_res[diag_res < 0], 3))
    cat("   Esto invalida el modelo. No se recomienda usar el modelo de segundo orden.\n")
  } else {
    cat("\n✅ No hay varianzas residuales negativas.\n")
  }
  
  # Comparar con ESEM 3F
  cat("\nComparación con ESEM 3F:\n")
  cat("  ESEM 3F CFI = 0.981, Segundo orden CFI =", round(ind_segundo_3["cfi"], 3), "\n")
  
} else {
  cat("❌ El modelo de segundo orden NO convergió.\n")
  cat("   Esto confirma que la estructura de 3 factores no es estable.\n")
}

cat("\n====================================================================\n")

# =====================================================================
# 7.5.4. MODELO DE SEGUNDO ORDEN CON 2 FACTORES (G -> F1 + F2)
# =====================================================================
cat("\n====================================================================\n")
cat("8.4. MODELO DE SEGUNDO ORDEN CON 2 FACTORES\n")
cat("====================================================================\n")

# Modelo: factor general G predice F1 y F2
modelo_segundo_2f <- '
  F1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  F2 =~ EROS2 + EROS5 + EROS6 + EROS9
  G =~ F1 + F2
'

# Ajustar
fit_segundo_2f <- cfa(modelo_segundo_2f, data = datos_3f, ordered = items_final,
                      estimator = "WLSMV", std.lv = TRUE)

# Verificar convergencia
if(!is.null(fit_segundo_2f) && lavInspect(fit_segundo_2f, "converged")) {
  cat("✅ Modelo de segundo orden (2 factores) convergió.\n")
  
  # Índices de ajuste
  ind_segundo_2f <- extraer_fit(fit_segundo_2f)
  cat("\nÍndices de ajuste:\n")
  print(round(ind_segundo_2f, 3))
  
  # Cargas de G sobre F1 y F2
  cat("\n--- Cargas del factor G sobre los factores de primer orden ---\n")
  cargas_g_2 <- standardizedSolution(fit_segundo_2f)
  cargas_g_2 <- cargas_g_2[cargas_g_2$op == "=~" & cargas_g_2$lhs == "G", 
                           c("rhs", "est.std")]
  cargas_g_2$est.std <- round(cargas_g_2$est.std, 3)
  print(cargas_g_2)
  
  # Varianza explicada en cada factor por G (R²)
  cat("\n--- Varianza de los factores explicada por G (R²) ---\n")
  r2_f1 <- cargas_g_2$est.std[1]^2
  r2_f2 <- cargas_g_2$est.std[2]^2
  cat("  F1 (Social):", round(r2_f1 * 100, 1), "%\n")
  cat("  F2 (Evitación):", round(r2_f2 * 100, 1), "%\n")
  
  # Ver si tiene sentido
  if(r2_f1 > 0.80 && r2_f2 > 0.80) {
    cat("\n✅ G explica >80% de la varianza de ambos factores. Tiene sentido usar una puntuación global.\n")
  } else {
    cat("\n⚠️ G explica menos del 80% de algún factor. La puntuación global no es homogénea.\n")
  }
  
} else {
  cat("❌ El modelo no convergió.\n")
}

cat("\n====================================================================\n")

# Calcular las 3 subescalas (exploratorio)
df_puntuaciones <- df_items
df_puntuaciones$Social_Activo <- rowSums(df_items[, c("EROS3", "EROS8")])
df_puntuaciones$Social_Afiliativo <- rowSums(df_items[, c("EROS1", "EROS4", "EROS10")])
df_puntuaciones$Evitacion <- rowSums(df_items[, c("EROS2", "EROS5", "EROS6", "EROS9")])

# Alfa de estas 3 subescalas (para tu informe secundario)
cat("Alfa de las 3 facetas exploratorias:\n")
cat("  Social_Activo (2 ítems):", psych::alpha(df_puntuaciones[, c("EROS3", "EROS8")])$total$raw_alpha, "\n")
cat("  Social_Afiliativo (3 ítems):", psych::alpha(df_puntuaciones[, c("EROS1", "EROS4", "EROS10")])$total$raw_alpha, "\n")
cat("  Evitacion (4 ítems):", psych::alpha(df_puntuaciones[, c("EROS2", "EROS5", "EROS6", "EROS9")])$total$raw_alpha, "\n")

# =====================================================================
# 8. ANÁLISIS IRT (GRADED RESPONSE MODEL) - VERSIÓN COMPATIBLE
# =====================================================================
cat("\n====================================================================\n")
cat("9. ANÁLISIS IRT (GRADED RESPONSE MODEL)\n")
cat("====================================================================\n")

# Crear carpeta para IRT si no existe
if(!dir.exists("resultados_irt")) dir.create("resultados_irt")

# Usar los 9 ítems finales
datos_irt <- df_items[, items_final]

# Ajustar modelo GRM (unidimensional)
cat("\nAjustando modelo GRM unidimensional...\n")
grm_total <- mirt(datos_irt, model = 1, itemtype = "graded", verbose = FALSE)
cat("✅ Modelo GRM ajustado.\n")

# ---------- 1. Parámetros de los ítems ----------
coef_grm <- coef(grm_total, IRTpars = TRUE, simplify = TRUE)$items
cat("\n========================================\n")
cat("PARÁMETROS IRT (a = discriminación, b = dificultad)\n")
cat("========================================\n")
print(round(coef_grm, 3))
write.csv(round(coef_grm, 3), "resultados_irt/Parametros_IRT.csv")

# ---------- 2. Información del test y error estándar ----------
theta_vals <- seq(-4, 4, length.out = 100)
test_info <- testinfo(grm_total, Theta = theta_vals)
se_vals <- 1 / sqrt(test_info)
max_info <- max(test_info)
theta_max <- theta_vals[which.max(test_info)]
min_se <- min(se_vals, na.rm = TRUE)

cat("\n========================================\n")
cat("INFORMACIÓN DEL TEST Y ERROR ESTÁNDAR\n")
cat("========================================\n")
cat("Máxima información:", round(max_info, 2), "en θ =", round(theta_max, 2), "\n")
cat("Mínimo error estándar (SE):", round(min_se, 3), "en θ =", round(theta_max, 2), "\n")

# Fiabilidad marginal
marg_rel <- tryCatch(marginal_rxx(grm_total), error = function(e) NA)
if(!is.na(marg_rel)) {
  cat("Fiabilidad marginal (IRT):", round(marg_rel, 3), "\n")
}

# ---------- 3. Gráficos (usando funciones básicas compatibles) ----------
cat("\nGenerando gráficos...\n")

# 3.1 Información del test + SE
png("resultados_irt/Informacion_SE_Test.png", width = 10, height = 6, units = "in", res = 300)
par(mfrow = c(1, 2))
plot(theta_vals, test_info, type = "l", lwd = 2, col = "blue",
     xlab = expression(theta), ylab = "Información",
     main = "Función de Información del Test",
     ylim = c(0, max_info * 1.1))
abline(v = theta_max, col = "red", lty = 2)
abline(h = max_info, col = "gray", lty = 3)
legend("topright", legend = c("Información", paste("Máx en θ =", round(theta_max, 2))),
       col = c("blue", "red"), lty = c(1, 2), bty = "n")

plot(theta_vals, se_vals, type = "l", lwd = 2, col = "darkgreen",
     xlab = expression(theta), ylab = "Error estándar (SE)",
     main = "Error Estándar de Medición",
     ylim = c(0, max(se_vals, na.rm = TRUE) * 1.1))
abline(v = theta_max, col = "red", lty = 2)
abline(h = min_se, col = "gray", lty = 3)
legend("topright", legend = c("SE", paste("Mín =", round(min_se, 3))),
       col = c("darkgreen", "red"), lty = c(1, 2), bty = "n")
par(mfrow = c(1, 1))
dev.off()
cat("✓ Gráfico de información y SE guardado.\n")

# 3.2 Curvas de información por ítem (usando extract.item + iteminfo)
# Extraemos cada ítem y calculamos su información en theta_vals
info_items <- matrix(NA, nrow = length(theta_vals), ncol = length(items_final))
colnames(info_items) <- items_final
for(i in 1:length(items_final)) {
  # Extraer el ítem como objeto S4
  item_obj <- extract.item(grm_total, i)
  # Calcular información para ese ítem en theta_vals
  # En versiones antiguas, iteminfo acepta un objeto ítem y Theta
  info_items[, i] <- iteminfo(item_obj, Theta = theta_vals)
}

# Graficar
png("resultados_irt/Informacion_Items.png", width = 10, height = 8, units = "in", res = 300)
matplot(theta_vals, info_items, type = "l", lwd = 2, 
        xlab = expression(theta), ylab = "Información del ítem",
        main = "Curvas de Información por Ítem", 
        col = rainbow(length(items_final)), lty = 1)
legend("topright", legend = items_final, col = rainbow(length(items_final)), 
       lty = 1, lwd = 2, cex = 0.7)
dev.off()
cat("✓ Gráfico de información por ítem guardado.\n")

# 3.3 Curvas características de los ítems (ICC) - usando plot con objetos extraídos
png("resultados_irt/ICC_Items.png", width = 12, height = 10, units = "in", res = 300)
par(mfrow = c(3, 3))
for(i in 1:length(items_final)) {
  item_obj <- extract.item(grm_total, i)
  # plot para objeto de ítem (funciona en versiones antiguas)
  plot(item_obj, xlim = c(-4, 4), main = items_final[i], 
       lwd = 2, col = rainbow(5))
}
par(mfrow = c(1, 1))
dev.off()
cat("✓ ICC de todos los ítems guardado.\n")

# 3.4 ICC individuales en una sola imagen (ya está hecho, pero lo dejamos también por separado)
# Si quieres archivos separados, puedes hacer un loop, pero ya tenemos uno combinado.

# ---------- 4. Puntuaciones Theta ----------
theta_scores <- fscores(grm_total, method = "EAP", full.scores = TRUE)
df_items$Theta_Total <- NA
df_items[complete.cases(datos_irt), "Theta_Total"] <- theta_scores[, 1]
if(exists("df_completo")) {
  df_completo$Theta_Total <- NA
  df_completo[complete.cases(datos_irt), "Theta_Total"] <- theta_scores[, 1]
}

# ---------- 5. Tabla de calidad de ítems (con contribución a la información) ----------
cat("\n========================================\n")
cat("EVALUACIÓN DE CALIDAD DE ÍTEMS SEGÚN IRT\n")
cat("========================================\n")

clasificacion_a <- function(a) {
  if(a >= 1.7) return("Excelente")
  else if(a >= 1.3) return("Bueno")
  else if(a >= 0.8) return("Moderado")
  else if(a >= 0.5) return("Bajo")
  else return("Muy bajo/Deficiente")
}

# Información máxima aportada por cada ítem (pico de su curva de información)
info_max_item <- apply(info_items, 2, max, na.rm = TRUE)
contribucion_relativa <- round(100 * info_max_item / sum(info_max_item), 1)

tabla_calidad <- data.frame(
  Item = rownames(coef_grm),
  a = round(coef_grm[, "a"], 3),
  Clasificacion = sapply(coef_grm[, "a"], clasificacion_a),
  Info_max = round(info_max_item, 2),
  Contribucion = paste0(contribucion_relativa, "%")
)
print(tabla_calidad, row.names = FALSE)
write.csv(tabla_calidad, "resultados_irt/Calidad_Items_IRT.csv", row.names = FALSE)

# ---------- 6. Resumen y recomendación ----------
cat("\n========================================\n")
cat("RESUMEN Y RECOMENDACIONES IRT\n")
cat("========================================\n")
items_malos <- tabla_calidad$Item[tabla_calidad$a < 0.60]
items_bajos <- tabla_calidad$Item[tabla_calidad$a >= 0.60 & tabla_calidad$a < 0.80]
items_excelentes <- tabla_calidad$Item[tabla_calidad$a >= 1.7]

if(length(items_malos) > 0) {
  cat("❌ Ítems con discriminación DEFICIENTE (a < 0.60):", 
      paste(items_malos, collapse = ", "), "\n")
  cat("   → Se recomienda ELIMINAR estos ítems.\n")
}
if(length(items_bajos) > 0) {
  cat("⚠️ Ítems con discriminación BAJA (0.60 ≤ a < 0.80):", 
      paste(items_bajos, collapse = ", "), "\n")
  cat("   → Se recomienda REVISAR o REFORMULAR estos ítems.\n")
}
if(length(items_excelentes) > 0) {
  cat("🌟 Ítems con discriminación EXCELENTE (a ≥ 1.7):", 
      paste(items_excelentes, collapse = ", "), "\n")
}

cat("\n📌 RESUMEN DEL TEST:\n")
cat("   • Máxima información:", round(max_info, 2), "en θ =", round(theta_max, 2), "\n")
cat("   • Mínimo error estándar:", round(min_se, 3), "\n")
if(!is.na(marg_rel)) {
  cat("   • Fiabilidad marginal:", round(marg_rel, 3), "\n")
}

# Top 3 ítems que más información aportan
top3 <- tabla_calidad[order(tabla_calidad$Info_max, decreasing = TRUE), ][1:3, "Item"]
cat("   • Ítems con mayor información:", paste(top3, collapse = ", "), "\n")

cat("\n✅ Análisis IRT completado.\n")
cat("====================================================================\n")

# =====================================================================
# 10. ANÁLISIS DE INVARIANZA DE MEDIDA (MULTIGRUPO) - CON RECODIFICACIÓN ROBUSTA
# =====================================================================
cat("\n====================================================================\n")
cat("10. ANÁLISIS DE INVARIANZA DE MEDIDA (RECODIFICACIÓN ROBUSTA)\n")
cat("====================================================================\n")

# Función para recodificar iterativamente hasta que todas las categorías tengan al menos 2 casos por grupo
recodificar_iterativo <- function(df, items, grupo) {
  df_rec <- df
  for(item in items) {
    # Tabla de contingencia
    tab <- table(df_rec[[item]], grupo)
    # Verificar si alguna celda tiene < 2
    if(any(tab < 2)) {
      cat("  ℹ️", item, ": combinando categorías...\n")
      # Obtener niveles únicos ordenados
      niveles <- sort(unique(df_rec[[item]]))
      # Iterar mientras haya problemas
      repeat {
        tab <- table(df_rec[[item]], grupo)
        # Si todas las celdas >= 2, salir
        if(all(tab >= 2)) break
        # Identificar categorías problemáticas (las que tienen <2 en algún grupo)
        cat_problem <- rownames(tab)[apply(tab, 1, function(x) any(x < 2))]
        if(length(cat_problem) == 0) break
        # Tomar la categoría problemática más baja o más alta
        cat_problem_num <- as.numeric(cat_problem)
        # Si la categoría es la mínima, fusionar con la siguiente
        if(min(cat_problem_num) == min(niveles)) {
          # Fusionar con la siguiente categoría
          valor_fusion <- min(niveles) + 1
          df_rec[[item]][df_rec[[item]] == min(niveles)] <- valor_fusion
          cat("    - Categoría", min(niveles), "fusionada con", valor_fusion, "\n")
        } else {
          # Fusionar con la anterior
          valor_fusion <- min(cat_problem_num) - 1
          df_rec[[item]][df_rec[[item]] == min(cat_problem_num)] <- valor_fusion
          cat("    - Categoría", min(cat_problem_num), "fusionada con", valor_fusion, "\n")
        }
        # Recalcular niveles
        niveles <- sort(unique(df_rec[[item]]))
      }
    }
  }
  return(df_rec)
}

# Función para dicotomizar/trichotomizar si aún falla
recodificar_trichotomizar <- function(df, items) {
  df_rec <- df
  for(item in items) {
    # Dividir en 3 categorías: bajo (0-1), medio (2), alto (3-4)
    df_rec[[item]] <- cut(df_rec[[item]], 
                          breaks = c(-0.5, 1.5, 2.5, 4.5),
                          labels = c("1", "2", "3"),
                          include.lowest = TRUE)
    df_rec[[item]] <- as.numeric(as.character(df_rec[[item]]))
  }
  return(df_rec)
}

# Función para crear grupos binarios
crear_grupo_binario <- function(variable, nombre, punto_corte = NULL) {
  if(is.numeric(variable)) {
    if(is.null(punto_corte)) punto_corte <- median(variable, na.rm = TRUE)
    grupo <- ifelse(variable <= punto_corte, paste0(nombre, "_bajo"), paste0(nombre, "_alto"))
  } else {
    tbl <- table(variable)
    if(length(tbl) > 2) {
      top2 <- names(sort(tbl, decreasing = TRUE))[1:2]
      variable <- ifelse(variable %in% top2, as.character(variable), NA)
      grupo <- variable
    } else {
      grupo <- as.character(variable)
    }
  }
  grupo <- factor(grupo)
  if(any(table(grupo) < 30)) {
    cat("\n⚠️ Grupo con menos de 30 casos en", nombre, "- se omite invarianza\n")
    return(NULL)
  }
  return(grupo)
}

# Variables disponibles
vars_disponibles <- c("Tiempo_consumo", "Trat_previos", "Sustancia")
vars_existentes <- intersect(vars_disponibles, names(df_eros))

if(length(vars_existentes) == 0) {
  cat("\n⚠️ No se encontraron variables de agrupación.\n")
} else {
  for(v in vars_existentes) {
    cat("\n========================================\n")
    cat("Analizando invarianza por:", v, "\n")
    cat("========================================\n")
    
    # Crear grupo
    if(v == "Tiempo_consumo") {
      grupo <- crear_grupo_binario(df_eros[[v]], "Tiempo")
      if(is.null(grupo)) next
    } else if(v == "Trat_previos") {
      grupo <- ifelse(df_eros[[v]] == 0, "Sin_tratamiento", "Con_tratamiento")
      grupo <- factor(grupo)
      if(any(table(grupo) < 30)) {
        cat("⚠️ Grupo con menos de 30 casos en Trat_previos - se omite\n")
        next
      }
    } else if(v == "Sustancia") {
      tbl <- table(df_eros[[v]])
      if(length(tbl) < 2) {
        cat("⚠️ Sustancia no tiene al menos dos categorías - se omite\n")
        next
      }
      top2 <- names(sort(tbl, decreasing = TRUE))[1:2]
      idx <- df_eros[[v]] %in% top2
      if(sum(idx) < 60) {
        cat("⚠️ Insuficientes casos en las dos principales sustancias - se omite\n")
        next
      }
      df_sub <- df_items[idx, items_final]
      grupo <- factor(df_eros[[v]][idx])
      cat("Sustancias seleccionadas:", paste(top2, collapse = " vs "), "\n")
      cat("N por grupo:\n"); print(table(grupo))
      
      # Recodificación iterativa
      cat("\nRecodificando categorías iterativamente...\n")
      df_sub_rec <- recodificar_iterativo(df_sub, items_final, grupo)
      
      # Verificar si aún hay problemas, si los hay, trichotomizar
      problemas <- FALSE
      for(item in items_final) {
        tab <- table(df_sub_rec[[item]], grupo)
        if(any(tab < 2)) { problemas <- TRUE; break }
      }
      if(problemas) {
        cat("  ⚠️ Aún hay categorías con <2 casos. Aplicando trichotomización (3 niveles)...\n")
        df_sub_rec <- recodificar_trichotomizar(df_sub_rec, items_final)
      }
      
      datos_grupo <- cbind(df_sub_rec, grupo = grupo)
      
      # Ajustar modelos
      cat("\nAjustando modelos de invarianza...\n")
      tryCatch({
        configural <- cfa(modelo_final, data = datos_grupo, 
                          group = "grupo", group.equal = NULL,
                          ordered = items_final, estimator = "WLSMV",
                          parameterization = "theta")
        metrico <- cfa(modelo_final, data = datos_grupo,
                       group = "grupo", group.equal = "loadings",
                       ordered = items_final, estimator = "WLSMV",
                       parameterization = "theta")
        escalar <- cfa(modelo_final, data = datos_grupo,
                       group = "grupo", group.equal = c("loadings", "intercepts"),
                       ordered = items_final, estimator = "WLSMV",
                       parameterization = "theta")
        
        invar_comp <- compareFit(configural, metrico, escalar)
        cat("\n✅ Invarianza completada para", v, "\n")
        print(invar_comp)
        
        # Extraer índices de ajuste
        fit_measures <- function(fit) {
          c(CFI = fitMeasures(fit, "cfi.robust"),
            RMSEA = fitMeasures(fit, "rmsea.robust"),
            SRMR = fitMeasures(fit, "srmr"))
        }
        fits <- list(Configural = fit_measures(configural),
                     Métrico = fit_measures(metrico),
                     Escalar = fit_measures(escalar))
        df_fits <- do.call(rbind, fits)
        cat("\n--- Índices de ajuste por modelo ---\n")
        print(round(df_fits, 4))
        
      }, error = function(e) {
        cat("⚠️ Error en el ajuste de modelos:", e$message, "\n")
      })
      next
    }
    
    # Para Tiempo_consumo y Trat_previos
    if(is.null(grupo)) next
    
    cat("Grupos:\n"); print(table(grupo))
    
    # Recodificación iterativa
    cat("\nRecodificando categorías iterativamente...\n")
    df_items_rec <- recodificar_iterativo(df_items[, items_final], items_final, grupo)
    
    # Verificar si aún hay problemas
    problemas <- FALSE
    for(item in items_final) {
      tab <- table(df_items_rec[[item]], grupo)
      if(any(tab < 2)) { problemas <- TRUE; break }
    }
    if(problemas) {
      cat("  ⚠️ Aún hay categorías con <2 casos. Aplicando trichotomización (3 niveles)...\n")
      df_items_rec <- recodificar_trichotomizar(df_items_rec, items_final)
    }
    
    datos_grupo <- cbind(df_items_rec, grupo = grupo)
    
    # Ajustar modelos
    cat("\nAjustando modelos de invarianza...\n")
    tryCatch({
      configural <- cfa(modelo_final, data = datos_grupo, 
                        group = "grupo", group.equal = NULL,
                        ordered = items_final, estimator = "WLSMV",
                        parameterization = "theta")
      metrico <- cfa(modelo_final, data = datos_grupo,
                     group = "grupo", group.equal = "loadings",
                     ordered = items_final, estimator = "WLSMV",
                     parameterization = "theta")
      escalar <- cfa(modelo_final, data = datos_grupo,
                     group = "grupo", group.equal = c("loadings", "intercepts"),
                     ordered = items_final, estimator = "WLSMV",
                     parameterization = "theta")
      
      invar_comp <- compareFit(configural, metrico, escalar)
      cat("\n✅ Invarianza completada para", v, "\n")
      print(invar_comp)
      
      # Extraer índices de ajuste
      fit_measures <- function(fit) {
        c(CFI = fitMeasures(fit, "cfi.robust"),
          RMSEA = fitMeasures(fit, "rmsea.robust"),
          SRMR = fitMeasures(fit, "srmr"))
      }
      fits <- list(Configural = fit_measures(configural),
                   Métrico = fit_measures(metrico),
                   Escalar = fit_measures(escalar))
      df_fits <- do.call(rbind, fits)
      cat("\n--- Índices de ajuste por modelo ---\n")
      print(round(df_fits, 4))
      
    }, error = function(e) {
      cat("⚠️ Error en el ajuste de modelos:", e$message, "\n")
    })
  }
}

cat("\n====================================================================\n")

# =====================================================================
# 11. ANÁLISIS DE FUNCIONAMIENTO DIFERENCIAL DEL ÍTEM (DIF) - VERSIÓN SIMPLIFICADA
# =====================================================================
cat("\n====================================================================\n")
cat("11. ANÁLISIS DIF (FUNCIONAMIENTO DIFERENCIAL DEL ÍTEM)\n")
cat("====================================================================\n")

# Cargar mirt
if(!require(mirt)) install.packages("mirt")
library(mirt)

# Función para recodificar categorías (evitar celdas vacías)
recodificar_categorias_dif <- function(df, items) {
  df_rec <- df
  for(item in items) {
    tab <- table(df[[item]])
    categorias_problema <- names(tab)[tab < 5]
    if(length(categorias_problema) > 0) {
      for(cat in categorias_problema) {
        cat_num <- as.numeric(cat)
        if(cat_num == 0) {
          df_rec[[item]][df_rec[[item]] == 0] <- 1
        } else if(cat_num == 4) {
          df_rec[[item]][df_rec[[item]] == 4] <- 3
        } else if(cat_num == 1) {
          df_rec[[item]][df_rec[[item]] == 1] <- 2
        } else if(cat_num == 2) {
          df_rec[[item]][df_rec[[item]] == 2] <- 3
        }
      }
      cat("  ℹ️", item, ": categorías recodificadas\n")
    }
  }
  return(df_rec)
}

# Función principal para DIF (simplificada)
analizar_dif_simple <- function(datos, grupo, nombre){
  
  grupo <- factor(grupo)
  
  completo <- complete.cases(datos, grupo)
  
  datos <- datos[completo,]
  
  grupo <- droplevels(grupo[completo])
  
  cat("\n========================================\n")
  cat("DIF para:",nombre,"\n")
  cat("========================================\n")
  
  print(table(grupo))
  
  datos <- recodificar_categorias_dif(datos,colnames(datos))
  
  cat("\nAjustando modelo de referencia...\n")
  
  modelo0 <- multipleGroup(
    datos,
    model=1,
    group=grupo,
    itemtype="graded",
    invariance=c("slopes","intercepts")
  )
  
  resultados <- data.frame()
  
  for(i in seq_along(colnames(datos))){
    
    item <- colnames(datos)[i]
    
    cat("Evaluando",item,"\n")
    
    inv <- setdiff(colnames(datos),item)
    
    modelo1 <- tryCatch(
      
      multipleGroup(
        datos,
        model=1,
        group=grupo,
        itemtype="graded",
        invariance=c("free_means",
                     "free_var",
                     inv)
      ),
      
      error=function(e) NULL
    )
    
    if(is.null(modelo1)){
      
      resultados <- rbind(resultados,
                          
                          data.frame(
                            
                            Item=item,
                            
                            X2=NA,
                            
                            df=NA,
                            
                            p=NA,
                            
                            DIF_sig="ND"
                            
                          )
      )
      
      next
    }
    
    cmp <- anova(modelo0,modelo1)
    
    resultados <- rbind(resultados,
                        
                        data.frame(
                          
                          Item=item,
                          
                          X2=round(cmp$X2[2],2),
                          
                          df=cmp$df[2],
                          
                          p=round(cmp$p[2],4),
                          
                          DIF_sig=ifelse(cmp$p[2]<0.05,"Sí","No")
                          
                        )
    )
    
  }
  
  print(resultados)
  
  write.csv(
    
    resultados,
    
    paste0("resultados/DIF_",nombre,".csv"),
    
    row.names=FALSE
    
  )
  
  if(any(resultados$DIF_sig=="Sí",na.rm=TRUE)){
    
    cat("\n⚠ Ítems con DIF:\n")
    
    print(resultados[resultados$DIF_sig=="Sí",])
    
  }else{
    
    cat("\n✅ No se detectó DIF significativo.\n")
    
  }
  
  invisible(resultados)
  
}

# ---------- Aplicar DIF a cada variable ----------
datos_items_dif <- df_items[, items_final]

# 1. Tiempo_consumo
if("Tiempo_consumo" %in% names(df_eros)) {
  med <- median(df_eros$Tiempo_consumo, na.rm = TRUE)
  grupo_tiempo <- ifelse(df_eros$Tiempo_consumo <= med, "Corto", "Largo")
  dif_tiempo <- analizar_dif_simple(datos_items_dif, grupo_tiempo, "Tiempo_consumo")
}

# 2. Trat_previos
if("Trat_previos" %in% names(df_eros)) {
  grupo_trat <- ifelse(df_eros$Trat_previos == 0, "Sin_tratamiento", "Con_tratamiento")
  dif_trat <- analizar_dif_simple(datos_items_dif, grupo_trat, "Trat_previos")
}

# 3. Sustancia (dos principales)
if("Sustancia" %in% names(df_eros)) {
  tbl <- table(df_eros$Sustancia)
  if(length(tbl) >= 2) {
    top2 <- names(sort(tbl, decreasing = TRUE))[1:2]
    idx <- df_eros$Sustancia %in% top2
    if(sum(idx) >= 60) {
      datos_sub <- datos_items_dif[idx, ]
      grupo_sub <- factor(df_eros$Sustancia[idx])
      dif_sust <- analizar_dif_simple(datos_sub, grupo_sub, "Sustancia")
    } else {
      cat("\n⚠️ Insuficientes casos para DIF por Sustancia (necesario al menos 30 por grupo)\n")
    }
  } else {
    cat("\n⚠️ Sustancia no tiene al menos dos categorías\n")
  }
}

cat("\n✅ Análisis DIF completado.\n")
cat("====================================================================\n")

# =====================================================================
# 12. ANÁLISIS COMPLEMENTARIOS (COMPLETO Y CORREGIDO)
# =====================================================================
cat("\n====================================================================\n")
cat("12. ANÁLISIS COMPLEMENTARIOS\n")
cat("====================================================================\n")

# Crear carpeta para resultados si no existe
if(!dir.exists("resultados")) dir.create("resultados")

# Asegurar que df_completo existe y tiene las columnas necesarias
if(!exists("df_completo")) {
  cat("⚠️ df_completo no encontrado. Creando...\n")
  df_completo <- df_eros
  df_completo$EROS_Total <- rowSums(df_items[, items_final], na.rm = TRUE)
  df_completo$EROS_Factor1 <- rowSums(df_items[, f1_items], na.rm = TRUE)
  df_completo$EROS_Factor2 <- rowSums(df_items[, f2_items], na.rm = TRUE)
} else {
  # Asegurar que las columnas de factores existen y son numéricas
  if(!"EROS_Factor1" %in% names(df_completo) || !is.numeric(df_completo$EROS_Factor1)) {
    df_completo$EROS_Factor1 <- rowSums(df_items[, f1_items], na.rm = TRUE)
  }
  if(!"EROS_Factor2" %in% names(df_completo) || !is.numeric(df_completo$EROS_Factor2)) {
    df_completo$EROS_Factor2 <- rowSums(df_items[, f2_items], na.rm = TRUE)
  }
  if(!"EROS_Total" %in% names(df_completo) || !is.numeric(df_completo$EROS_Total)) {
    df_completo$EROS_Total <- rowSums(df_items[, items_final], na.rm = TRUE)
  }
}

# ============================================
# 12.1 BAREMOS COMPLETOS (percentiles y estadísticos)
# ============================================
cat("\n========================================\n")
cat("12.1 BAREMOS Y ESTADÍSTICOS DESCRIPTIVOS\n")
cat("========================================\n")

# Función para calcular baremos completos
calcular_baremos <- function(datos, nombre, columna) {
  vals <- datos[[columna]]
  vals <- vals[!is.na(vals)]
  if(length(vals) == 0) return(NULL)
  
  stats <- data.frame(
    Medida = nombre,
    N = length(vals),
    Media = round(mean(vals), 2),
    SD = round(sd(vals), 2),
    Min = round(min(vals), 1),
    Max = round(max(vals), 1),
    Asimetria = round(psych::skew(vals), 3),
    Curtosis = round(psych::kurtosi(vals), 3)
  )
  
  p <- quantile(vals, probs = c(0.01, 0.05, 0.10, 0.20, 0.25, 0.30, 0.40, 
                                0.50, 0.60, 0.70, 0.75, 0.80, 0.90, 0.95, 0.99), na.rm = TRUE)
  p_df <- data.frame(
    Medida = nombre,
    P01 = round(p[1], 1),
    P05 = round(p[2], 1),
    P10 = round(p[3], 1),
    P20 = round(p[4], 1),
    P25 = round(p[5], 1),
    P30 = round(p[6], 1),
    P40 = round(p[7], 1),
    P50 = round(p[8], 1),
    P60 = round(p[9], 1),
    P70 = round(p[10], 1),
    P75 = round(p[11], 1),
    P80 = round(p[12], 1),
    P90 = round(p[13], 1),
    P95 = round(p[14], 1),
    P99 = round(p[15], 1)
  )
  
  return(list(stats = stats, percentiles = p_df))
}

# Calcular baremos
baremo_total <- calcular_baremos(df_completo, "EROS Total", "EROS_Total")
baremo_f1 <- calcular_baremos(df_completo, "Factor 1 (Social)", "EROS_Factor1")
baremo_f2 <- calcular_baremos(df_completo, "Factor 2 (Evitación)", "EROS_Factor2")

# Combinar estadísticos
tabla_estadisticos <- rbind(
  baremo_total$stats,
  baremo_f1$stats,
  baremo_f2$stats
)
cat("\n--- Estadísticos descriptivos ---\n")
print(tabla_estadisticos, row.names = FALSE)
write.csv(tabla_estadisticos, "resultados/Estadisticos_Descriptivos_EROS.csv", row.names = FALSE)

# Combinar percentiles
tabla_percentiles <- rbind(
  baremo_total$percentiles,
  baremo_f1$percentiles,
  baremo_f2$percentiles
)
cat("\n--- Percentiles ---\n")
print(tabla_percentiles, row.names = FALSE)
write.csv(tabla_percentiles, "resultados/Percentiles_EROS.csv", row.names = FALSE)

# Clasificación por niveles (bajo, medio, alto) basada en percentiles
# Usando P25 y P75 como puntos de corte
niveles <- data.frame(
  Medida = tabla_percentiles$Medida,
  Bajo = paste0("< ", tabla_percentiles$P25),
  Medio = paste0(tabla_percentiles$P25, " - ", tabla_percentiles$P75),
  Alto = paste0("> ", tabla_percentiles$P75)
)
cat("\n--- Clasificación por niveles (P25 y P75) ---\n")
print(niveles, row.names = FALSE)
write.csv(niveles, "resultados/Niveles_EROS.csv", row.names = FALSE)

# ============================================
# 12.2 BAREMOS POR SEXO (si está disponible)
# ============================================
if("Sexo" %in% names(df_completo)) {
  cat("\n========================================\n")
  cat("12.2 BAREMOS POR SEXO\n")
  cat("========================================\n")
  
  sexos_presentes <- names(table(df_completo$Sexo))[table(df_completo$Sexo) >= 10]
  if(length(sexos_presentes) >= 1) {
    baremos_sexo <- data.frame()
    for(sexo in sexos_presentes) {
      df_sexo <- df_completo[df_completo$Sexo == sexo, ]
      stats_sexo <- data.frame(
        Sexo = sexo,
        N = nrow(df_sexo),
        Media_Total = round(mean(df_sexo$EROS_Total, na.rm = TRUE), 2),
        SD_Total = round(sd(df_sexo$EROS_Total, na.rm = TRUE), 2),
        Media_F1 = round(mean(df_sexo$EROS_Factor1, na.rm = TRUE), 2),
        SD_F1 = round(sd(df_sexo$EROS_Factor1, na.rm = TRUE), 2),
        Media_F2 = round(mean(df_sexo$EROS_Factor2, na.rm = TRUE), 2),
        SD_F2 = round(sd(df_sexo$EROS_Factor2, na.rm = TRUE), 2)
      )
      baremos_sexo <- rbind(baremos_sexo, stats_sexo)
    }
    cat("\n--- Estadísticos por sexo ---\n")
    print(baremos_sexo, row.names = FALSE)
    write.csv(baremos_sexo, "resultados/Baremos_por_Sexo.csv", row.names = FALSE)
  }
}

# ============================================
# 12.3 VALIDEZ DE GRUPOS CONOCIDOS (COMPARACIONES)
# ============================================
cat("\n========================================\n")
cat("12.3 VALIDEZ DE GRUPOS CONOCIDOS\n")
cat("========================================\n")

# Función mejorada para comparar grupos
comparar_grupos_mejorado <- function(df, variable, nombre) {
  if(!variable %in% names(df)) {
    cat("⚠️ Variable", nombre, "no encontrada.\n")
    return(NULL)
  }
  
  # Determinar la variable de agrupación
  if(is.numeric(df[[variable]])) {
    # Dividir por mediana
    med <- median(df[[variable]], na.rm = TRUE)
    grupo <- ifelse(df[[variable]] <= med, "Bajo", "Alto")
    df_temp <- df
    df_temp$Grupo <- factor(grupo)
    cat("\n---", nombre, "(dividido por mediana =", round(med, 2), ") ---\n")
  } else {
    # Variable categórica: tomar los dos grupos más frecuentes con n >= 15
    tbl <- table(df[[variable]])
    grupos_validos <- names(tbl)[tbl >= 15]
    if(length(grupos_validos) < 2) {
      cat("⚠️", nombre, "tiene menos de 2 grupos con n >= 15.\n")
      return(NULL)
    }
    top2 <- grupos_validos[order(tbl[grupos_validos], decreasing = TRUE)][1:2]
    idx <- df[[variable]] %in% top2
    if(sum(idx) < 30) {
      cat("⚠️", nombre, "tiene grupos muy pequeños para comparar.\n")
      return(NULL)
    }
    df_temp <- df[idx, ]
    df_temp$Grupo <- factor(df[[variable]][idx])
    cat("\n---", nombre, "(", paste(top2, collapse = " vs "), ") ---\n")
  }
  
  cat("Grupos:\n"); print(table(df_temp$Grupo))
  
  # Estadísticos descriptivos por grupo
  cat("\nEstadísticos por grupo (Media ± SD):\n")
  for(var in c("EROS_Total", "EROS_Factor1", "EROS_Factor2")) {
    cat(var, ":\n")
    print(by(df_temp[[var]], df_temp$Grupo, function(x) {
      paste0(round(mean(x, na.rm = TRUE), 2), " ± ", round(sd(x, na.rm = TRUE), 2))
    }))
  }
  
  # Pruebas t y tamaños de efecto
  resultados <- data.frame(
    Variable = character(),
    t = numeric(),
    gl = numeric(),
    p = numeric(),
    d_Cohen = numeric(),
    stringsAsFactors = FALSE
  )
  
  for(var in c("EROS_Total", "EROS_Factor1", "EROS_Factor2")) {
    test <- t.test(df_temp[[var]] ~ df_temp$Grupo)
    # Calcular d de Cohen
    grupos <- levels(df_temp$Grupo)
    m1 <- mean(df_temp[[var]][df_temp$Grupo == grupos[1]], na.rm = TRUE)
    m2 <- mean(df_temp[[var]][df_temp$Grupo == grupos[2]], na.rm = TRUE)
    sd_pooled <- sqrt((var(df_temp[[var]][df_temp$Grupo == grupos[1]], na.rm = TRUE) + 
                         var(df_temp[[var]][df_temp$Grupo == grupos[2]], na.rm = TRUE)) / 2)
    d <- (m1 - m2) / sd_pooled
    
    resultados <- rbind(resultados, data.frame(
      Variable = var,
      t = round(test$statistic, 3),
      gl = round(test$parameter, 2),
      p = round(test$p.value, 4),
      d_Cohen = round(d, 3)
    ))
  }
  
  cat("\n--- Pruebas t y tamaños de efecto ---\n")
  print(resultados, row.names = FALSE)
  
  # Interpretación
  cat("\n--- Interpretación ---\n")
  for(i in 1:nrow(resultados)) {
    if(resultados$p[i] < 0.05) {
      cat("  ✅", resultados$Variable[i], ": diferencia significativa (p < 0.05, d =", 
          resultados$d_Cohen[i], ")\n")
      if(abs(resultados$d_Cohen[i]) >= 0.8) cat("     → Efecto grande\n")
      else if(abs(resultados$d_Cohen[i]) >= 0.5) cat("     → Efecto moderado\n")
      else cat("     → Efecto pequeño\n")
    } else {
      cat("  ❌", resultados$Variable[i], ": no significativo (p =", 
          resultados$p[i], ", d =", resultados$d_Cohen[i], ")\n")
    }
  }
  
  return(resultados)
}

# Aplicar a variables disponibles
vars_grupos <- intersect(c("Sexo", "Estado", "Razon_salida", "Tiempo_consumo", "Trat_previos"), 
                         names(df_completo))
resultados_grupos <- list()
for(v in vars_grupos) {
  res <- comparar_grupos_mejorado(df_completo, v, v)
  if(!is.null(res)) resultados_grupos[[v]] <- res
}

# ============================================
# 12.4 ANÁLISIS DE SESGOS DE RESPUESTA
# ============================================
cat("\n========================================\n")
cat("12.4 ANÁLISIS DE SESGOS DE RESPUESTA\n")
cat("========================================\n")

respuestas <- df_items[, items_final]

# 1. Respuestas extremas (0 y 4)
prop_extremos <- apply(respuestas, 1, function(x) mean(x %in% c(0, 4), na.rm = TRUE))
cat("--- Respuestas extremas (0 o 4) ---\n")
cat("  Media =", round(mean(prop_extremos), 3), "\n")
cat("  SD =", round(sd(prop_extremos), 3), "\n")
cat("  Rango =", round(min(prop_extremos), 3), "-", round(max(prop_extremos), 3), "\n")
cat("  Porcentaje de sujetos con >50% extremos:", 
    round(100 * mean(prop_extremos > 0.5), 1), "%\n")

# 2. Aquiescencia (media general)
media_general <- mean(as.matrix(respuestas), na.rm = TRUE)
cat("\n--- Tendencia central (aquiescencia) ---\n")
cat("  Media general (escala 0-4, punto medio = 2):", round(media_general, 3), "\n")
if(media_general > 2.5) {
  cat("  → Tendencia a puntuar ALTO (sesgo de aquiescencia)\n")
} else if(media_general < 1.5) {
  cat("  → Tendencia a puntuar BAJO (sesgo de negatividad)\n")
} else {
  cat("  → Sin sesgo evidente (en torno al punto medio)\n")
}

# 3. Varianza de respuesta (indica discriminación)
varianza_items <- apply(respuestas, 2, var, na.rm = TRUE)
cat("\n--- Varianza por ítem ---\n")
print(round(varianza_items, 3))
cat("  Varianza media:", round(mean(varianza_items), 3), "\n")
if(mean(varianza_items) < 0.5) {
  cat("  → Baja variabilidad: los ítems pueden ser poco discriminatorios\n")
} else {
  cat("  → Variabilidad adecuada\n")
}

# 4. Distribución de puntuaciones totales
cat("\n--- Distribución de la puntuación total ---\n")
breaks <- seq(0, 40, by = 5)
hist_total <- hist(df_completo$EROS_Total, breaks = breaks, plot = FALSE)
cat("  Frecuencias por intervalo:\n")
for(i in 1:length(hist_total$counts)) {
  cat("    ", hist_total$breaks[i], "-", hist_total$breaks[i+1], ":", 
      hist_total$counts[i], "sujetos (", round(100 * hist_total$counts[i] / nrow(df_completo), 1), "%)\n")
}

# ============================================
# 12.5 PODER ESTADÍSTICO POST-HOC
# ============================================
cat("\n========================================\n")
cat("12.5 PODER ESTADÍSTICO POST-HOC\n")
cat("========================================\n")

if(require(pwr)) {
  n <- nrow(df_completo)
  cat("Tamaño de muestra total:", n, "\n\n")
  
  # Para correlaciones
  poderes_cor <- data.frame(
    r = c(0.10, 0.20, 0.30, 0.40, 0.50),
    Poder = NA
  )
  for(i in 1:nrow(poderes_cor)) {
    poderes_cor$Poder[i] <- pwr.r.test(n = n, r = poderes_cor$r[i], sig.level = 0.05)$power
  }
  cat("--- Poder para detectar correlaciones (n =", n, ") ---\n")
  print(round(poderes_cor, 3))
  
  # Para t-test (dos grupos)
  cat("\n--- Poder para detectar diferencias entre dos grupos (n total =", n, ") ---\n")
  poderes_t <- data.frame(
    d = c(0.20, 0.30, 0.40, 0.50, 0.60, 0.80),
    Poder = NA
  )
  for(i in 1:nrow(poderes_t)) {
    poderes_t$Poder[i] <- pwr.t.test(n = round(n/2), d = poderes_t$d[i], 
                                     sig.level = 0.05, type = "two.sample")$power
  }
  print(round(poderes_t, 3))
  
  # Para ANOVA (3 grupos)
  cat("\n--- Poder para detectar diferencias en ANOVA (3 grupos, n total =", n, ") ---\n")
  poderes_anova <- data.frame(
    f = c(0.10, 0.15, 0.20, 0.25, 0.30, 0.40),
    Poder = NA
  )
  for(i in 1:nrow(poderes_anova)) {
    poderes_anova$Poder[i] <- pwr.anova.test(k = 3, n = round(n/3), 
                                             f = poderes_anova$f[i], sig.level = 0.05)$power
  }
  print(round(poderes_anova, 3))
  
  # Interpretación
  cat("\n--- Interpretación del poder estadístico ---\n")
  poder_cor_20 <- poderes_cor$Poder[poderes_cor$r == 0.20]
  poder_t_50 <- poderes_t$Poder[poderes_t$d == 0.50]
  
  if(poder_cor_20 > 0.80) {
    cat("  ✅ Poder adecuado (>0.80) para detectar correlaciones moderadas (r=0.20)\n")
  } else {
    cat("  ⚠️ Poder insuficiente (<0.80) para detectar correlaciones moderadas\n")
  }
  
  if(poder_t_50 > 0.80) {
    cat("  ✅ Poder adecuado (>0.80) para detectar diferencias moderadas (d=0.50)\n")
  } else {
    cat("  ⚠️ Poder insuficiente (<0.80) para detectar diferencias moderadas\n")
  }
  
} else {
  cat("Paquete 'pwr' no disponible. Instalar con: install.packages('pwr')\n")
}

# ============================================
# 12.6 CARACTERÍSTICAS DE LA MUESTRA (CORREGIDO)
# ============================================
cat("\n========================================\n")
cat("12.6 CARACTERÍSTICAS DE LA MUESTRA\n")
cat("========================================\n")

# Asegurar que df_completo tiene las columnas necesarias
if(!"EROS_Factor1" %in% names(df_completo)) {
  df_completo$EROS_Factor1 <- rowSums(df_items[, f1_items], na.rm = TRUE)
}
if(!"EROS_Factor2" %in% names(df_completo)) {
  df_completo$EROS_Factor2 <- rowSums(df_items[, f2_items], na.rm = TRUE)
}

# Crear tabla resumen
tabla_muestra <- data.frame(
  Variable = character(),
  Categoria = character(),
  n = numeric(),
  Porcentaje = numeric(),
  stringsAsFactors = FALSE
)

# Función auxiliar para añadir filas
anadir_fila <- function(var, cat, n, pct) {
  return(data.frame(Variable = var, Categoria = cat, n = n, Porcentaje = pct, stringsAsFactors = FALSE))
}

# Edad
if("Edad" %in% names(df_completo)) {
  edad <- df_completo$Edad
  edad <- edad[!is.na(edad)]
  if(length(edad) > 0) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Edad", paste0("Media (SD)"), round(mean(edad), 1), round(sd(edad), 1)))
    edad_cat <- cut(edad, breaks = c(0, 25, 35, 45, 55, 100), 
                    labels = c("18-25", "26-35", "36-45", "46-55", "56+"))
    freq_edad <- table(edad_cat)
    for(cat in names(freq_edad)) {
      tabla_muestra <- rbind(tabla_muestra, 
                             anadir_fila("Edad (categorías)", cat, freq_edad[cat], 
                                         round(100 * freq_edad[cat] / sum(freq_edad), 1)))
    }
  }
}

# Sexo
if("Sexo" %in% names(df_completo)) {
  freq_sexo <- table(df_completo$Sexo)
  for(sex in names(freq_sexo)) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Sexo", sex, freq_sexo[sex], 
                                       round(100 * freq_sexo[sex] / sum(freq_sexo), 1)))
  }
}

# Estado
if("Estado" %in% names(df_completo)) {
  freq_estado <- table(df_completo$Estado)
  for(est in names(freq_estado)) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Estado", est, freq_estado[est], 
                                       round(100 * freq_estado[est] / sum(freq_estado), 1)))
  }
}

# Tiempo_consumo
if("Tiempo_consumo" %in% names(df_completo)) {
  tc <- df_completo$Tiempo_consumo
  tc <- tc[!is.na(tc)]
  if(length(tc) > 0) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Tiempo_consumo", paste0("Media (SD)"), round(mean(tc), 1), round(sd(tc), 1)))
    tc_cat <- cut(tc, breaks = c(0, 2, 5, 10, 20, 100), 
                  labels = c("<2 años", "2-5 años", "6-10 años", "11-20 años", ">20 años"))
    freq_tc <- table(tc_cat)
    for(cat in names(freq_tc)) {
      tabla_muestra <- rbind(tabla_muestra, 
                             anadir_fila("Tiempo_consumo (categorías)", cat, freq_tc[cat], 
                                         round(100 * freq_tc[cat] / sum(freq_tc), 1)))
    }
  }
}

# Tratamientos previos
if("Trat_previos" %in% names(df_completo)) {
  tp <- df_completo$Trat_previos
  tp <- tp[!is.na(tp)]
  if(length(tp) > 0) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Trat_previos", paste0("Media (SD)"), round(mean(tp), 1), round(sd(tp), 1)))
    tp_cat <- ifelse(tp == 0, "Ninguno", ifelse(tp == 1, "1 tratamiento", "2+ tratamientos"))
    freq_tp <- table(tp_cat)
    for(cat in names(freq_tp)) {
      tabla_muestra <- rbind(tabla_muestra, 
                             anadir_fila("Trat_previos (categorías)", cat, freq_tp[cat], 
                                         round(100 * freq_tp[cat] / sum(freq_tp), 1)))
    }
  }
}

# Sustancia principal
if("Sustancia" %in% names(df_completo)) {
  freq_sust <- table(df_completo$Sustancia)
  top5 <- sort(freq_sust, decreasing = TRUE)[1:min(5, length(freq_sust))]
  for(sust in names(top5)) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Sustancia principal", sust, top5[sust], 
                                       round(100 * top5[sust] / sum(freq_sust), 1)))
  }
  otras <- sum(freq_sust) - sum(top5)
  if(otras > 0) {
    tabla_muestra <- rbind(tabla_muestra, 
                           anadir_fila("Sustancia principal", "Otras", otras, 
                                       round(100 * otras / sum(freq_sust), 1)))
  }
}

# Mostrar tabla
cat("\n--- Características de la muestra ---\n")
print(tabla_muestra, row.names = FALSE)

# Guardar
write.csv(tabla_muestra, "resultados/Caracteristicas_Muestra.csv", row.names = FALSE)

# ============================================
# 12.7 CORRELACIONES CON VARIABLES RELEVANTES
# ============================================
cat("\n========================================\n")
cat("12.7 CORRELACIONES CON VARIABLES RELEVANTES\n")
cat("========================================\n")

vars_num <- intersect(c("Edad", "Tiempo_consumo", "Trat_previos"), names(df_completo))
if(length(vars_num) > 0) {
  df_cor <- df_completo[, c("EROS_Total", "EROS_Factor1", "EROS_Factor2", vars_num)]
  df_cor <- na.omit(df_cor)
  
  if(nrow(df_cor) > 10) {
    matriz_cor <- cor(df_cor, use = "pairwise.complete.obs")
    cat("\n--- Matriz de correlaciones ---\n")
    print(round(matriz_cor, 3))
    write.csv(round(matriz_cor, 3), "resultados/Correlaciones_EROS_Variables.csv")
    
    # Interpretación
    cat("\n--- Interpretación de correlaciones significativas (|r| > 0.15) ---\n")
    for(var in vars_num) {
      if(var %in% colnames(matriz_cor)) {
        r_total <- matriz_cor["EROS_Total", var]
        r_f1 <- matriz_cor["EROS_Factor1", var]
        r_f2 <- matriz_cor["EROS_Factor2", var]
        
        if(!is.na(r_total) && abs(r_total) > 0.15) {
          cat("  •", var, "→ Total: r =", round(r_total, 3), 
              ifelse(r_total > 0, " (positiva)", " (negativa)"), "\n")
        }
        if(!is.na(r_f1) && abs(r_f1) > 0.15) {
          cat("  •", var, "→ Factor 1: r =", round(r_f1, 3),
              ifelse(r_f1 > 0, " (positiva)", " (negativa)"), "\n")
        }
        if(!is.na(r_f2) && abs(r_f2) > 0.15) {
          cat("  •", var, "→ Factor 2: r =", round(r_f2, 3),
              ifelse(r_f2 > 0, " (positiva)", " (negativa)"), "\n")
        }
      }
    }
  }
}

# ============================================
# 12.8 RESUMEN EJECUTIVO
# ============================================
cat("\n========================================\n")
cat("12.8 RESUMEN EJECUTIVO\n")
cat("========================================\n")

cat("\n📊 CARACTERÍSTICAS DE LA MUESTRA:\n")
cat("  • N total:", nrow(df_completo), "\n")
if("Sexo" %in% names(df_completo)) {
  freq_sexo <- table(df_completo$Sexo)
  cat("  • Sexo:", paste(names(freq_sexo), "=", freq_sexo, collapse = ", "), "\n")
}
if("Edad" %in% names(df_completo)) {
  edad <- df_completo$Edad
  edad <- edad[!is.na(edad)]
  if(length(edad) > 0) {
    cat("  • Edad: M =", round(mean(edad), 1), ", SD =", round(sd(edad), 1), 
        ", rango =", min(edad), "-", max(edad), "\n")
  }
}

cat("\n📈 PUNTUACIONES EROS (9 ítems):\n")
cat("  • Total: M =", round(mean(df_completo$EROS_Total, na.rm = TRUE), 2),
    ", SD =", round(sd(df_completo$EROS_Total, na.rm = TRUE), 2), 
    ", rango =", min(df_completo$EROS_Total, na.rm = TRUE), "-", 
    max(df_completo$EROS_Total, na.rm = TRUE), "\n")
cat("  • Factor 1 (Social): M =", round(mean(df_completo$EROS_Factor1, na.rm = TRUE), 2),
    ", SD =", round(sd(df_completo$EROS_Factor1, na.rm = TRUE), 2), "\n")
cat("  • Factor 2 (Evitación): M =", round(mean(df_completo$EROS_Factor2, na.rm = TRUE), 2),
    ", SD =", round(sd(df_completo$EROS_Factor2, na.rm = TRUE), 2), "\n")

cat("\n🔍 PRINCIPALES HALLAZGOS:\n")
# Extraer la variable con mayor diferencia en grupos conocidos
if(exists("resultados_grupos") && length(resultados_grupos) > 0) {
  max_d <- 0
  var_max <- ""
  for(nombre in names(resultados_grupos)) {
    res <- resultados_grupos[[nombre]]
    if(!is.null(res) && "d_Cohen" %in% names(res)) {
      d_total <- abs(res$d_Cohen[res$Variable == "EROS_Total"])
      if(length(d_total) > 0 && !is.na(d_total) && d_total > max_d) {
        max_d <- d_total
        var_max <- nombre
      }
    }
  }
  if(max_d > 0.2) {
    cat("  • Mayor diferencia en grupos conocidos:", var_max, 
        "(d =", round(max_d, 3), ")\n")
  }
}

cat("\n📊 PODER ESTADÍSTICO:\n")
if(exists("poder_cor_20") && exists("poder_t_50")) {
  cat("  • Para correlaciones (r=0.20):", round(poder_cor_20, 3), "\n")
  cat("  • Para diferencias de medias (d=0.50):", round(poder_t_50, 3), "\n")
}

cat("\n✅ Análisis complementarios completados.\n")
cat("====================================================================\n")

# =====================================================================
# 15. ANÁLISIS DE TEST-RETEST Y SENSIBILIDAD AL CAMBIO (CORREGIDO)
# =====================================================================
cat("\n====================================================================\n")
cat("15. ANÁLISIS DE TEST-RETEST Y SENSIBILIDAD AL CAMBIO\n")
cat("====================================================================\n")

# Verificar que df_registro existe
if(!exists("df_registro")) {
  cat("⚠️ Cargando registro quincenal...\n")
  ruta_registro <- "C:/Users/saraq/Mi unidad/Pacientes Under The Tree Potrerillos/Archivos excel/Registro Quincenal/Registro Quincenal BADS EROS ATQ.xlsx"
  df_registro <- readxl::read_xlsx(ruta_registro, sheet = "EROS")
}
cat("✓ Registro quincenal cargado:", nrow(df_registro), "filas\n")

# Calcular puntuaciones si no existen
if(!"PD" %in% names(df_registro)) {
  df_registro$PD <- rowSums(df_registro[, paste0("P", 1:10)], na.rm = TRUE)
}
# Factor 1 (Social): P1, P3, P4, P8, P10
df_registro$F1_Social <- rowSums(df_registro[, c("P1", "P3", "P4", "P8", "P10")], na.rm = TRUE)
# Factor 2 (Evitación): P2, P5, P6, P9
df_registro$F2_Evitacion <- rowSums(df_registro[, c("P2", "P5", "P6", "P9")], na.rm = TRUE)

# Reorganizar a formato ancho usando dplyr::select explícitamente
library(tidyr)
library(dplyr)

df_ancho_total <- df_registro %>%
  dplyr::select(ID, Tiempo, PD) %>%
  pivot_wider(id_cols = ID, names_from = Tiempo, values_from = PD, names_prefix = "Total_")

df_ancho_f1 <- df_registro %>%
  dplyr::select(ID, Tiempo, F1_Social) %>%
  pivot_wider(id_cols = ID, names_from = Tiempo, values_from = F1_Social, names_prefix = "F1_")

df_ancho_f2 <- df_registro %>%
  dplyr::select(ID, Tiempo, F2_Evitacion) %>%
  pivot_wider(id_cols = ID, names_from = Tiempo, values_from = F2_Evitacion, names_prefix = "F2_")

# Unir todo
df_ancho <- df_ancho_total %>%
  left_join(df_ancho_f1, by = "ID") %>%
  left_join(df_ancho_f2, by = "ID")

cat("\nSujetos con al menos una medición:", nrow(df_ancho), "\n")

# Seleccionar tiempos T1 y T3 (o primera y última)
if("Total_T1" %in% names(df_ancho) & "Total_T3" %in% names(df_ancho)) {
  t1 <- "Total_T1"; t3 <- "Total_T3"
  f1_t1 <- "F1_T1"; f1_t3 <- "F1_T3"
  f2_t1 <- "F2_T1"; f2_t3 <- "F2_T3"
  cat("✓ Usando T1 y T3\n")
} else {
  cat("⚠️ T1/T3 no disponibles. Usando primera y última medición.\n")
  for(prefix in c("Total", "F1", "F2")) {
    cols <- grep(paste0("^", prefix, "_T"), names(df_ancho), value = TRUE)
    df_ancho[[paste0(prefix, "_Primera")]] <- apply(df_ancho[, cols], 1, function(x) x[which(!is.na(x))[1]])
    df_ancho[[paste0(prefix, "_Ultima")]] <- apply(df_ancho[, cols], 1, function(x) x[rev(which(!is.na(x)))[1]])
  }
  t1 <- "Total_Primera"; t3 <- "Total_Ultima"
  f1_t1 <- "F1_Primera"; f1_t3 <- "F1_Ultima"
  f2_t1 <- "F2_Primera"; f2_t3 <- "F2_Ultima"
}

# Filtrar sujetos con ambas mediciones
df_TR <- df_ancho[!is.na(df_ancho[[t1]]) & !is.na(df_ancho[[t3]]), ]
cat("Sujetos con ambas mediciones:", nrow(df_TR), "\n")

if(nrow(df_TR) < 10) {
  cat("❌ N insuficiente para test-retest.\n")
} else {
  # Función para calcular ICC y estadísticos
  calcular_testretest <- function(df, var1, var2, nombre) {
    x <- df[[var1]]
    y <- df[[var2]]
    n <- length(x)
    
    pearson <- cor(x, y, method = "pearson", use = "complete.obs")
    spearman <- cor(x, y, method = "spearman", use = "complete.obs")
    
    icc_res <- irr::icc(cbind(x, y), model = "twoway", type = "agreement", unit = "single")
    icc_val <- icc_res$value
    icc_lb <- icc_res$lb
    icc_ub <- icc_res$ub
    
    sd_x <- sd(x, na.rm = TRUE)
    eem <- sd_x * sqrt(1 - icc_val)
    cmd <- 1.96 * sqrt(2) * eem
    
    t_test <- t.test(x, y, paired = TRUE)
    d_cohen <- (mean(y) - mean(x)) / sd_x
    
    return(data.frame(
      Medida = nombre,
      N = n,
      Media_T1 = round(mean(x, na.rm = TRUE), 2),
      Media_T3 = round(mean(y, na.rm = TRUE), 2),
      Pearson = round(pearson, 3),
      Spearman = round(spearman, 3),
      ICC = round(icc_val, 3),
      IC_inf = round(icc_lb, 3),
      IC_sup = round(icc_ub, 3),
      EEM = round(eem, 2),
      CMD_95 = round(cmd, 2),
      Diferencia = round(mean(y - x, na.rm = TRUE), 2),
      t_pareada = round(t_test$statistic, 3),
      p_valor = round(t_test$p.value, 4),
      d_Cohen = round(d_cohen, 3)
    ))
  }
  
  # Calcular para Total, F1 y F2
  res_total <- calcular_testretest(df_TR, t1, t3, "Total (9 ítems)")
  res_f1 <- calcular_testretest(df_TR, f1_t1, f1_t3, "Factor 1 (Social)")
  res_f2 <- calcular_testretest(df_TR, f2_t1, f2_t3, "Factor 2 (Evitación)")
  
  tabla_TR <- rbind(res_total, res_f1, res_f2)
  
  cat("\n========================================\n")
  cat("RESULTADOS DE TEST-RETEST\n")
  cat("========================================\n")
  print(tabla_TR, row.names = FALSE)
  
  write.csv(tabla_TR, "resultados/Tabla_TestRetest_Completa.csv", row.names = FALSE)
  
  # Gráfico de Bland-Altman (solo para Total)
  x <- df_TR[[t1]]
  y <- df_TR[[t3]]
  media <- (x + y) / 2
  diferencia <- y - x
  df_ba <- data.frame(media, diferencia)
  
  p_ba <- ggplot(df_ba, aes(x = media, y = diferencia)) +
    geom_point(alpha = 0.6, color = "blue") +
    geom_hline(yintercept = mean(diferencia), linetype = "dashed", color = "red", size = 0.8) +
    geom_hline(yintercept = mean(diferencia) + 1.96 * sd(diferencia), linetype = "dotted", color = "darkred") +
    geom_hline(yintercept = mean(diferencia) - 1.96 * sd(diferencia), linetype = "dotted", color = "darkred") +
    labs(
      title = "Bland-Altman: EROS Total (T1 vs T3)",
      subtitle = paste("ICC =", round(tabla_TR$ICC[1], 3), "| N =", nrow(df_TR)),
      x = "Media de ambas evaluaciones",
      y = "Diferencia (T3 - T1)"
    ) +
    theme_minimal()
  
  print(p_ba)
  ggsave("graficos/Bland_Altman_EROS_Total.png", p_ba, width = 7, height = 5)
  
  # Interpretación
  cat("\n========================================\n")
  cat("INTERPRETACIÓN DE LA FIABILIDAD TEMPORAL\n")
  cat("========================================\n")
  for(i in 1:nrow(tabla_TR)) {
    icc <- tabla_TR$ICC[i]
    cat("\n", tabla_TR$Medida[i], ":")
    if(icc >= 0.90) cat(" Excelente (ICC ≥ 0.90)")
    else if(icc >= 0.75) cat(" Buena (ICC ≥ 0.75)")
    else if(icc >= 0.60) cat(" Aceptable (ICC ≥ 0.60)")
    else cat(" Deficiente (ICC < 0.60)")
    cat(" - EEM =", tabla_TR$EEM[i], "puntos")
  }
  cat("\n\n✅ Test-retest completado.\n")
}

cat("\n====================================================================\n")

# =====================================================================
# ANÁLISIS BAYESIANO DE TEST-RETEST (ICC y EEM) - SIN STAN NI RTOOLS
# =====================================================================
cat("\n========================================\n")
cat("ANÁLISIS BAYESIANO DE TEST-RETEST\n")
cat("(Bootstrap bayesiano - sin Rtools)\n")
cat("========================================\n")

# Verificar que df_TR existe
if(!exists("df_TR") || nrow(df_TR) < 10) {
  stop("❌ No hay datos para test-retest. Ejecuta primero la sección 15.")
}

# Instalar/ cargar paquetes necesarios
if(!require(irr, quietly = TRUE)) {
  install.packages("irr")
  library(irr)
}
if(!require(ggplot2, quietly = TRUE)) {
  install.packages("ggplot2")
  library(ggplot2)
}

# ---------- 1. Estimación puntual del ICC (clásico) ----------
# Usamos el modelo ICC(2,1) (dos mediciones, efecto aleatorio del sujeto)
# Equivalente a "two-way random effects, absolute agreement"
icc_clasico <- irr::icc(
  df_TR[, c(t1, t3)],  # asumiendo que t1 y t3 son nombres de columnas
  model = "twoway",
  type = "agreement",
  unit = "single"
)
cat("\n--- ICC clásico (puntual) ---\n")
print(icc_clasico$value)
cat("  IC 95% (clásico):", icc_clasico$lbound, "-", icc_clasico$ubound, "\n")

# Guardamos el valor puntual y los límites para referencia
icc_puntual <- icc_clasico$value

# ---------- 2. Función para calcular ICC con pesos ----------
# Para el modelo de dos mediciones por sujeto, el ICC se puede calcular como:
#   var_between / (var_between + var_within)
# donde var_within = media de (diferencia^2 / 2) para cada sujeto,
# y var_between = varianza de las medias de cada sujeto.
# Todo esto ponderado por los pesos del bootstrap bayesiano.

compute_weighted_icc <- function(datos, pesos) {
  # datos: data.frame con columnas ID, t1, t3 (o dos mediciones)
  # pesos: vector de longitud n (número de sujetos) que suman 1
  n <- nrow(datos)
  
  # Medias por sujeto (promedio de las dos medidas)
  medias_sujeto <- rowMeans(datos[, c(t1, t3)], na.rm = TRUE)
  
  # Diferencia al cuadrado por sujeto
  dif2 <- (datos[[t1]] - datos[[t3]])^2
  
  # Media ponderada global
  media_global <- sum(pesos * medias_sujeto)
  
  # Varianza entre sujetos ponderada (varianza de las medias)
  var_entre <- sum(pesos * (medias_sujeto - media_global)^2)
  # Ajuste por el sesgo: en el bootstrap bayesiano se usa directamente la varianza ponderada
  # pero para mantener consistencia con la fórmula habitual, dividimos por (1 - sum(pesos^2))
  # si queremos estimador insesgado; sin embargo, en el contexto bayesiano no es necesario.
  # Para simplicidad, usamos la varianza muestral ponderada sin corrección,
  # que es la que se usa en el cálculo del ICC con pesos.
  
  # Varianza dentro de sujetos ponderada: promedio ponderado de (diferencia^2 / 2)
  var_within <- sum(pesos * (dif2 / 2))
  
  # ICC
  icc <- var_entre / (var_entre + var_within)
  return(icc)
}

# ---------- 3. Bootstrap bayesiano (Dirichlet(1,...,1)) ----------
set.seed(123)  # para reproducibilidad
n_sujetos <- nrow(df_TR)
B <- 5000  # número de muestras posteriores

# Preasignar vector para guardar los ICC simulados
icc_posterior <- numeric(B)

for (b in 1:B) {
  # Generar pesos a partir de una Dirichlet(1,...,1) = exponenciales(1) normalizadas
  # Equivalente a sample con reemplazo ponderado, pero más suave
  pesos <- rexp(n_sujetos, rate = 1)
  pesos <- pesos / sum(pesos)
  
  # Calcular ICC ponderado
  icc_posterior[b] <- compute_weighted_icc(df_TR, pesos)
}

# ---------- 4. Estadísticos posteriores ----------
cat("\n--- Distribución posterior del ICC (bootstrap bayesiano) ---\n")
cat("  Media =", round(mean(icc_posterior), 3), "\n")
cat("  Mediana =", round(median(icc_posterior), 3), "\n")
cat("  IC 95% (percentil) =", round(quantile(icc_posterior, 0.025), 3), "-", 
    round(quantile(icc_posterior, 0.975), 3), "\n")
cat("  Desviación estándar =", round(sd(icc_posterior), 3), "\n")

# Probabilidades de umbrales
prob_icc_60 <- mean(icc_posterior > 0.60)
prob_icc_70 <- mean(icc_posterior > 0.70)
cat("\n--- Probabilidad de superar umbrales ---\n")
cat("  P(ICC > 0.60) =", round(prob_icc_60 * 100, 1), "%\n")
cat("  P(ICC > 0.70) =", round(prob_icc_70 * 100, 1), "%\n")

# Interpretación bayesiana
cat("\n--- Interpretación bayesiana (umbral 0.60) ---\n")
if(prob_icc_60 < 0.05) {
  cat("  ✅ Evidencia sólida de que ICC < 0.60 (probabilidad < 5%).\n")
} else if(prob_icc_60 < 0.25) {
  cat("  ⚠️ Evidencia moderada de que ICC < 0.60 (probabilidad < 25%).\n")
} else {
  cat("  ❌ No hay evidencia suficiente para afirmar que ICC < 0.60.\n")
}

# ---------- 5. Gráfico de la densidad posterior ----------
df_posterior <- data.frame(icc = icc_posterior)

p_icc <- ggplot(df_posterior, aes(x = icc)) +
  geom_density(fill = "steelblue", alpha = 0.5) +
  geom_vline(xintercept = 0.60, linetype = "dashed", color = "red", size = 0.8) +
  geom_vline(xintercept = 0.70, linetype = "dashed", color = "darkgreen", size = 0.8) +
  geom_vline(xintercept = icc_puntual, linetype = "dotted", color = "black", size = 0.8) +
  annotate("text", x = 0.62, y = 1.5, label = "Umbral 0.60", color = "red", size = 3, hjust = 0) +
  annotate("text", x = 0.72, y = 1.5, label = "Umbral 0.70", color = "darkgreen", size = 3, hjust = 0) +
  labs(
    title = "Distribución posterior del ICC (test-retest)",
    subtitle = paste("N =", n_sujetos, "| Media =", round(mean(icc_posterior), 3), 
                     "| IC95%: [", round(quantile(icc_posterior, 0.025), 3), ", ", 
                     round(quantile(icc_posterior, 0.975), 3), "]"),
    x = "ICC", y = "Densidad"
  ) +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold"))

print(p_icc)
# Guardar gráfico (crear carpeta si no existe)
if(!dir.exists("graficos")) dir.create("graficos")
ggsave("graficos/ICC_Bayesiano_TestRetest.png", p_icc, width = 7, height = 5)

cat("\n✅ Análisis bayesiano completado. Gráfico guardado en 'graficos/ICC_Bayesiano_TestRetest.png'\n")
cat("   (Método: bootstrap bayesiano con prior Dirichlet(1,...,1) - sin Rtools)\n")

# ---------- Análisis bayesiano por factor ----------
cat("\n========================================\n")
cat("ANÁLISIS BAYESIANO POR FACTOR\n")
cat("========================================\n")

# Función para ejecutar bootstrap bayesiano para un par de columnas
analizar_icc_bayesiano <- function(df, col1, col2, nombre, B = 5000) {
  n_sujetos <- nrow(df)
  icc_posterior <- numeric(B)
  
  for (b in 1:B) {
    pesos <- rexp(n_sujetos, rate = 1)
    pesos <- pesos / sum(pesos)
    
    # Calcular ICC ponderado
    medias_sujeto <- rowMeans(df[, c(col1, col2)], na.rm = TRUE)
    dif2 <- (df[[col1]] - df[[col2]])^2
    media_global <- sum(pesos * medias_sujeto)
    var_entre <- sum(pesos * (medias_sujeto - media_global)^2)
    var_within <- sum(pesos * (dif2 / 2))
    icc_posterior[b] <- var_entre / (var_entre + var_within)
  }
  
  # Estadísticos
  media <- mean(icc_posterior)
  mediana <- median(icc_posterior)
  ic_inf <- quantile(icc_posterior, 0.025)
  ic_sup <- quantile(icc_posterior, 0.975)
  prob_60 <- mean(icc_posterior > 0.60)
  prob_70 <- mean(icc_posterior > 0.70)
  
  cat("\n---", nombre, "---\n")
  cat("  Media =", round(media, 3), "\n")
  cat("  Mediana =", round(mediana, 3), "\n")
  cat("  IC 95% = [", round(ic_inf, 3), ", ", round(ic_sup, 3), "]\n")
  cat("  P(ICC > 0.60) =", round(prob_60 * 100, 1), "%\n")
  cat("  P(ICC > 0.70) =", round(prob_70 * 100, 1), "%\n")
  
  if(prob_60 < 0.05) {
    cat("  ✅ Evidencia sólida de ICC < 0.60\n")
  } else if(prob_60 < 0.25) {
    cat("  ⚠️ Evidencia moderada de ICC < 0.60\n")
  } else {
    cat("  ❌ No hay evidencia suficiente\n")
  }
  
  return(list(media = media, icc_posterior = icc_posterior))
}

# Ejecutar para Factor 1 y Factor 2
if(any(grepl("^F1_", names(df_TR)))) {
  res_f1 <- analizar_icc_bayesiano(df_TR, "F1_T1", "F1_T3", "Factor 1 (Social)")
}
if(any(grepl("^F2_", names(df_TR)))) {
  res_f2 <- analizar_icc_bayesiano(df_TR, "F2_T1", "F2_T3", "Factor 2 (Evitación)")
}

# ---------- EEM y CMD desde la posterior ----------
cat("\n========================================\n")
cat("EEM Y CMD DESDE LA DISTRIBUCIÓN POSTERIOR\n")
cat("========================================\n")

# Usar la posterior del ICC para calcular EEM y CMD
sd_T1 <- sd(df_TR[[t1]], na.rm = TRUE)

eem_posterior <- sd_T1 * sqrt(1 - icc_posterior)
cmd_posterior <- 1.96 * sqrt(2) * eem_posterior

cat("\n--- EEM (Error Estándar de Medida) ---\n")
cat("  Media =", round(mean(eem_posterior), 2), "puntos\n")
cat("  IC 95% = [", round(quantile(eem_posterior, 0.025), 2), ", ", 
    round(quantile(eem_posterior, 0.975), 2), "]\n")

cat("\n--- CMD (Cambio Mínimo Detectable al 95%) ---\n")
cat("  Media =", round(mean(cmd_posterior), 2), "puntos\n")
cat("  IC 95% = [", round(quantile(cmd_posterior, 0.025), 2), ", ", 
    round(quantile(cmd_posterior, 0.975), 2), "]\n")

# Interpretación: ¿qué cambio en puntuación es real?
cat("\n--- Interpretación clínica ---\n")
cat("  Un cambio de", round(mean(cmd_posterior), 1), "puntos en EROS Total\n")
cat("  es necesario para considerar que hay un cambio real (no error de medición).\n")

# ---------- Gráfico comparativo de ICCs ----------
if(exists("res_f1") && exists("res_f2")) {
  df_compare <- data.frame(
    ICC = c(icc_posterior, res_f1$icc_posterior, res_f2$icc_posterior),
    Factor = rep(c("Total", "Factor 1", "Factor 2"), 
                 each = length(icc_posterior))
  )
  
  p_compare <- ggplot(df_compare, aes(x = ICC, fill = Factor)) +
    geom_density(alpha = 0.4) +
    geom_vline(xintercept = 0.60, linetype = "dashed", color = "red") +
    labs(title = "Distribución posterior del ICC por factor",
         subtitle = paste("N =", nrow(df_TR)),
         x = "ICC", y = "Densidad") +
    theme_minimal() +
    theme(legend.position = "bottom")
  print(p_compare)
  ggsave("graficos/ICC_Comparativo_Factores.png", p_compare, width = 8, height = 5)
}

# =====================================================================
# ANÁLISIS LONGITUDINAL COMPLETO (TODOS LOS TIEMPOS)
# =====================================================================
cat("\n====================================================================\n")
cat("ANÁLISIS LONGITUDINAL DE TODOS LOS TIEMPOS\n")
cat("====================================================================\n")

# Asegurar que df_ancho existe (con todas las mediciones)
if(!exists("df_ancho") || nrow(df_ancho) < 10) {
  cat("⚠️ Reconstruyendo df_ancho desde df_registro...\n")
  # Asegurar que df_registro tiene PD y F1_Social, F2_Evitacion
  if(!"F1_Social" %in% names(df_registro)) {
    df_registro$F1_Social <- rowSums(df_registro[, c("P1", "P3", "P4", "P8", "P10")], na.rm = TRUE)
  }
  if(!"F2_Evitacion" %in% names(df_registro)) {
    df_registro$F2_Evitacion <- rowSums(df_registro[, c("P2", "P5", "P6", "P9")], na.rm = TRUE)
  }
  
  df_ancho_total <- df_registro %>%
    dplyr::select(ID, Tiempo, PD) %>%
    pivot_wider(id_cols = ID, names_from = Tiempo, values_from = PD, names_prefix = "Total_")
  
  df_ancho_f1 <- df_registro %>%
    dplyr::select(ID, Tiempo, F1_Social) %>%
    pivot_wider(id_cols = ID, names_from = Tiempo, values_from = F1_Social, names_prefix = "F1_")
  
  df_ancho_f2 <- df_registro %>%
    dplyr::select(ID, Tiempo, F2_Evitacion) %>%
    pivot_wider(id_cols = ID, names_from = Tiempo, values_from = F2_Evitacion, names_prefix = "F2_")
  
  df_ancho <- df_ancho_total %>%
    left_join(df_ancho_f1, by = "ID") %>%
    left_join(df_ancho_f2, by = "ID")
}

# ---- 1. ICC para todos los pares de tiempos (ordenados numéricamente) -----
cat("\n========================================\n")
cat("ICC para pares de tiempos (todos los pares con N >= 10)\n")
cat("========================================\n")

# Obtener columnas de Total y extraer el número de tiempo (T1, T2, ...)
cols_total <- grep("^Total_T", names(df_ancho), value = TRUE)
# Extraer el número de tiempo (ej. de "Total_T1" -> 1)
num_tiempo <- as.numeric(gsub("Total_T", "", cols_total))
# Ordenar según el número de tiempo
cols_total <- cols_total[order(num_tiempo)]
tiempos_ordenados <- gsub("Total_", "", cols_total)

cat("Tiempos ordenados cronológicamente:", paste(tiempos_ordenados, collapse = ", "), "\n")

# Función para calcular ICC entre dos columnas (devuelve NA si N < 10)
icc_pair <- function(df, col1, col2, min_n = 10) {
  x <- df[[col1]]
  y <- df[[col2]]
  completo <- complete.cases(x, y)
  n <- sum(completo)
  if(n < min_n) return(NA)
  icc_res <- irr::icc(cbind(x[completo], y[completo]), 
                      model = "twoway", type = "agreement", unit = "single")
  return(icc_res$value)
}

# Calcular ICC para todos los pares posibles (con N >= 10)
resultados_pares <- data.frame(
  Tiempo1 = character(),
  Tiempo2 = character(),
  Intervalo = numeric(),
  ICC = numeric(),
  N = integer(),
  stringsAsFactors = FALSE
)

for(i in 1:(length(cols_total)-1)) {
  for(j in (i+1):length(cols_total)) {
    c1 <- cols_total[i]
    c2 <- cols_total[j]
    t1 <- gsub("Total_", "", c1)
    t2 <- gsub("Total_", "", c2)
    n <- sum(complete.cases(df_ancho[[c1]], df_ancho[[c2]]))
    if(n >= 10) {
      icc <- icc_pair(df_ancho, c1, c2, min_n = 10)
      if(!is.na(icc)) {
        # Calcular intervalo en número de tiempos (ej. T1 a T3 -> 2)
        intervalo <- abs(as.numeric(gsub("T", "", t1)) - as.numeric(gsub("T", "", t2)))
        resultados_pares <- rbind(resultados_pares, data.frame(
          Tiempo1 = t1,
          Tiempo2 = t2,
          Intervalo = intervalo,
          ICC = round(icc, 3),
          N = n,
          stringsAsFactors = FALSE
        ))
      }
    }
  }
}

if(nrow(resultados_pares) > 0) {
  cat("\n--- ICC para todos los pares con N >= 10 ---\n")
  print(resultados_pares)
  
  # Gráfico de ICC vs Intervalo
  p_icc_intervalo <- ggplot(resultados_pares, aes(x = Intervalo, y = ICC, size = N)) +
    geom_point(alpha = 0.6) +
    geom_smooth(method = "lm", se = TRUE, color = "blue") +
    labs(
      title = "Estabilidad del test-retest en función del intervalo",
      subtitle = paste("N total de sujetos:", nrow(df_ancho)),
      x = "Intervalo en número de tiempos (ej. T1-T3 = 2)",
      y = "ICC (2,1) acuerdo absoluto"
    ) +
    theme_minimal() +
    scale_size_continuous(name = "N (sujetos)")
  
  print(p_icc_intervalo)
  ggsave("graficos/ICC_vs_Intervalo.png", p_icc_intervalo, width = 7, height = 5)
  
  # Correlación entre intervalo e ICC (esperada negativa si la estabilidad disminuye)
  cor_test <- cor.test(resultados_pares$Intervalo, resultados_pares$ICC, method = "spearman")
  cat("\n--- Relación entre intervalo e ICC ---\n")
  cat("  Correlación de Spearman (intervalo vs ICC): r =", round(cor_test$estimate, 3), 
      ", p =", round(cor_test$p.value, 4), "\n")
  if(cor_test$estimate < -0.3 && cor_test$p.value < 0.05) {
    cat("  ✅ Correlación negativa significativa: el ICC disminuye con el tiempo.\n")
    cat("     → La escala mide cambios reales a largo plazo.\n")
  } else {
    cat("  ⚠️ No se detecta una disminución clara del ICC con el tiempo.\n")
  }
} else {
  cat("⚠️ No hay suficientes pares con N >= 10 para calcular ICC.\n")
}

# ---------- 2. Consistencia interna (Alfa) en cada tiempo ----------
cat("\n========================================\n")
cat("Consistencia interna (Alfa) en cada tiempo\n")
cat("========================================\n")

# Extraer tiempos únicos del registro
tiempos <- sort(unique(df_registro$Tiempo))
tabla_alfa <- data.frame(
  Tiempo = character(),
  Alfa = numeric(),
  N = integer(),
  stringsAsFactors = FALSE
)

for(t in tiempos) {
  df_t <- df_registro[df_registro$Tiempo == t, paste0("P", 1:10)]
  if(nrow(df_t) >= 10) {
    alpha_t <- psych::alpha(df_t, check.keys = TRUE)$total$raw_alpha
    tabla_alfa <- rbind(tabla_alfa, data.frame(
      Tiempo = t,
      Alfa = round(alpha_t, 3),
      N = nrow(df_t)
    ))
  }
}
cat("\n--- Alfa de Cronbach por tiempo ---\n")
print(tabla_alfa)

# Si el alfa es alto (≥0.70) en todos los tiempos, la baja estabilidad no es por mala medición.
if(all(tabla_alfa$Alfa >= 0.70, na.rm = TRUE)) {
  cat("\n✅ La consistencia interna es adecuada en todos los tiempos. La baja estabilidad refleja cambios reales.\n")
} else {
  cat("\n⚠️ Algunos tiempos tienen alfa < 0.70, lo que puede contribuir a la baja estabilidad.\n")
}

# ---------- 3. Modelo de crecimiento latente (trayectoria) ----------
cat("\n========================================\n")
cat("Modelo de crecimiento latente (trayectoria)\n")
cat("========================================\n")

# Seleccionar columnas de Total con al menos 3 tiempos válidos
cols_validas <- cols_total[sapply(cols_total, function(c) sum(!is.na(df_ancho[[c]])) >= 10)]
if(length(cols_validas) >= 3) {
  # Crear data frame para lavaan
  df_lc <- df_ancho[, cols_validas]
  # Renombrar a y1, y2, ...
  names(df_lc) <- paste0("y", 1:length(cols_validas))
  df_lc <- df_lc[complete.cases(df_lc), ]  # eliminar filas con NA en todas
  if(nrow(df_lc) >= 20) {
    # Modelo de crecimiento lineal
    modelo_lc <- paste0(
      'i =~ 1*y1 + 1*y2 + 1*y3', 
      if(length(cols_validas) > 3) paste0(' + ', paste0('1*y', 4:length(cols_validas), collapse = ' + ')),
      '\ns =~ 0*y1 + 1*y2 + 2*y3',
      if(length(cols_validas) > 3) paste0(' + ', paste0((3:(length(cols_validas)-1)), '*y', 4:length(cols_validas), collapse = ' + ')),
      '\ni ~~ i\ns ~~ s\ni ~~ s\n'
    )
    # Añadir residuos iguales
    modelo_lc <- paste0(modelo_lc, 
                        paste0('y', 1:length(cols_validas), ' ~~ r*', 'y', 1:length(cols_validas), collapse = '\n'))
    
    fit_lc <- tryCatch({
      lavaan::growth(modelo_lc, data = df_lc, estimator = "MLR")
    }, error = function(e) NULL)
    
    if(!is.null(fit_lc) && lavaan::lavInspect(fit_lc, "converged")) {
      cat("\n--- Modelo de crecimiento lineal ---\n")
      summary(fit_lc, fit.measures = TRUE, standardized = TRUE)
      
      # Extraer pendiente media y su significancia
      pendiente <- lavaan::parameterEstimates(fit_lc)
      pendiente <- pendiente[pendiente$lhs == "s" & pendiente$op == "~1", ]
      if(nrow(pendiente) > 0) {
        cat("\nPendiente media (cambio por tiempo):", round(pendiente$est, 3), 
            ", p =", round(pendiente$pvalue, 4), "\n")
        if(pendiente$pvalue < 0.05) {
          cat("  ✅ Cambio significativo a lo largo del tiempo.\n")
          if(pendiente$est > 0) cat("     → Aumento de reforzadores (mejora).\n")
          else cat("     → Disminución de reforzadores (empeoramiento).\n")
        } else {
          cat("  ❌ No hay cambio significativo a lo largo del tiempo.\n")
        }
      }
    } else {
      cat("⚠️ El modelo de crecimiento no convergió. Puede deberse a falta de datos.\n")
    }
  } else {
    cat("⚠️ Insuficientes casos completos para el modelo de crecimiento (N=", nrow(df_lc), ").\n")
  }
} else {
  cat("⚠️ Se necesitan al menos 3 tiempos con datos válidos para el modelo de crecimiento.\n")
}

# ---------- 4. Sensibilidad al cambio: comparar alta vs fuga ----------
cat("\n========================================\n")
cat("Sensibilidad al cambio: Alta vs Fuga/Abandono\n")
cat("========================================\n")

# Si tienes información del estado final de los pacientes en df_registro
if("Estado" %in% names(df_registro)) {
  # Tomar el último estado registrado para cada ID
  ultimo_estado <- df_registro %>%
    group_by(ID) %>%
    slice_max(order_by = as.Date(Fecha, format = "%d/%m/%Y"), n = 1) %>%
    dplyr::select(ID, Estado_final = Estado)
  
  # Unir con df_ancho
  df_sensibilidad <- df_ancho %>%
    left_join(ultimo_estado, by = "ID") %>%
    filter(Estado_final %in% c("Alta", "Fuga", "Abandono"))
  
  if(nrow(df_sensibilidad) >= 20) {
    # Crear variable de grupo: Éxito (Alta) vs Fracaso (Fuga/Abandono)
    df_sensibilidad$Grupo <- ifelse(df_sensibilidad$Estado_final == "Alta", "Alta", "Fuga_Abandono")
    
    # Calcular cambio T1 -> T última (usando primera y última medición disponibles)
    # Para cada sujeto, tomar la primera y última columna de Total disponible
    df_sensibilidad$Primera <- apply(df_sensibilidad[, cols_total], 1, function(x) x[which(!is.na(x))[1]])
    df_sensibilidad$Ultima <- apply(df_sensibilidad[, cols_total], 1, function(x) x[rev(which(!is.na(x)))[1]])
    df_sensibilidad$Cambio <- df_sensibilidad$Ultima - df_sensibilidad$Primera
    
    # Comparar cambio entre grupos
    test_cambio <- t.test(Cambio ~ Grupo, data = df_sensibilidad)
    cat("\n--- Comparación de cambio (Alta vs Fuga/Abandono) ---\n")
    cat("  Cambio en Alta: M =", round(mean(df_sensibilidad$Cambio[df_sensibilidad$Grupo == "Alta"], na.rm = TRUE), 2), "\n")
    cat("  Cambio en Fuga/Abandono: M =", round(mean(df_sensibilidad$Cambio[df_sensibilidad$Grupo == "Fuga_Abandono"], na.rm = TRUE), 2), "\n")
    cat("  t =", round(test_cambio$statistic, 3), ", p =", round(test_cambio$p.value, 4), "\n")
    
    if(test_cambio$p.value < 0.05) {
      cat("  ✅ Diferencia significativa: los pacientes que se dan de alta muestran un cambio mayor (o diferente).\n")
      cat("     → La escala es sensible al cambio clínico.\n")
    } else {
      cat("  ❌ No hay diferencia significativa en el cambio entre grupos.\n")
    }
  } else {
    cat("⚠️ Insuficientes casos para comparar cambio (N =", nrow(df_sensibilidad), ").\n")
  }
}

cat("\n✅ Análisis longitudinal completado.\n")
cat("====================================================================\n")

# =====================================================================
# MODELO DE EFECTOS MIXTOS PARA ICC GLOBAL (todos los tiempos)
# =====================================================================
cat("\n========================================\n")
cat("ICC GLOBAL (todos los tiempos) mediante modelo mixto\n")
cat("========================================\n")

# Preparar datos en formato largo (ya tienes df_registro con PD)
# Asegurar que solo usamos sujetos con al menos 2 mediciones
ids_con_repetidas <- df_registro %>%
  group_by(ID) %>%
  filter(n() >= 2) %>%
  pull(ID) %>%
  unique()

if(length(ids_con_repetidas) >= 20) {
  df_largo <- df_registro %>%
    filter(ID %in% ids_con_repetidas) %>%
    dplyr::select(ID, Tiempo, PD) %>%
    na.omit()
  
  # Ajustar modelo mixto con intercepto aleatorio por sujeto
  library(lme4)
  modelo_mixto <- lmer(PD ~ 1 + (1 | ID), data = df_largo)
  
  # Extraer varianzas
  var_entre <- as.numeric(VarCorr(modelo_mixto)$ID)
  var_residual <- attr(VarCorr(modelo_mixto), "sc")^2
  icc_global <- var_entre / (var_entre + var_residual)
  
  cat("\n--- Resultados del modelo mixto ---\n")
  cat("  Varianza entre sujetos:", round(var_entre, 2), "\n")
  cat("  Varianza residual:", round(var_residual, 2), "\n")
  cat("  ICC global (todos los tiempos):", round(icc_global, 3), "\n")
  
  # Intervalo de confianza bootstrap (opcional, si hay suficientes sujetos)
  if(length(ids_con_repetidas) >= 30) {
    # Bootstrap no paramétrico (muestreo de sujetos)
    set.seed(123)
    B <- 500
    icc_boot <- numeric(B)
    for(b in 1:B) {
      ids_sample <- sample(ids_con_repetidas, replace = TRUE)
      df_boot <- df_largo[df_largo$ID %in% ids_sample, ]
      # Ajustar modelo en cada muestra
      fit_boot <- tryCatch(lmer(PD ~ 1 + (1 | ID), data = df_boot), error = function(e) NULL)
      if(!is.null(fit_boot)) {
        var_entre_b <- as.numeric(VarCorr(fit_boot)$ID)
        var_res_b <- attr(VarCorr(fit_boot), "sc")^2
        icc_boot[b] <- var_entre_b / (var_entre_b + var_res_b)
      } else {
        icc_boot[b] <- NA
      }
    }
    icc_boot <- icc_boot[!is.na(icc_boot)]
    if(length(icc_boot) > 100) {
      cat("  IC 95% (bootstrap): [", round(quantile(icc_boot, 0.025), 3), ", ",
          round(quantile(icc_boot, 0.975), 3), "]\n")
    }
  }
} else {
  cat("⚠️ Se necesitan al menos 20 sujetos con mediciones repetidas.\n")
}

# =====================================================================
# 16. VALIDACIÓN CON 8 ÍTEMS (ELIMINANDO EROS6)
# =====================================================================

# =====================================================================
# AFE CON 8 ÍTEMS (SIN EROS6)
# =====================================================================
cat("\n====================================================================\n")
cat("AFE EXPLORATORIO CON 8 ÍTEMS\n")
cat("====================================================================\n")

# Usar datos de 8 ítems (ya creados: datos_8)
# Matriz de correlaciones policóricas
poly_corr_8 <- psych::polychoric(datos_8)$rho
rownames(poly_corr_8) <- colnames(poly_corr_8) <- items_8

# 1. Adecuación muestral
KMO_8 <- psych::KMO(poly_corr_8)
cat("\n--- KMO y Bartlett ---\n")
cat("KMO global:", round(KMO_8$MSA, 3), "\n")
cat("KMO por ítem:\n"); print(round(KMO_8$MSAi, 3))

bartlett_8 <- psych::cortest.bartlett(poly_corr_8, n = nrow(datos_8))
cat("Test de Bartlett: χ² =", round(bartlett_8$chisq, 2), ", gl =", bartlett_8$df,
    ", p =", format.pval(bartlett_8$p.value, digits = 4), "\n")

# 2. Autovalores y análisis paralelo
ev_8 <- eigen(poly_corr_8)$values
cat("\n--- Autovalores ---\n")
print(round(ev_8, 3))

# Análisis paralelo
parallel_8 <- psych::fa.parallel(poly_corr_8, n.obs = nrow(datos_8), 
                                 fm = "ml", fa = "fa", n.iter = 100, plot = TRUE)
cat("\nAnálisis paralelo sugiere", parallel_8$nfact, "factores\n")

# 3. AFE con 1, 2 y 3 factores (rotación oblimin)
efa_8_1 <- psych::fa(poly_corr_8, nfactors = 1, fm = "ml", rotate = "oblimin", n.obs = nrow(datos_8))
efa_8_2 <- psych::fa(poly_corr_8, nfactors = 2, fm = "ml", rotate = "oblimin", n.obs = nrow(datos_8))
efa_8_3 <- psych::fa(poly_corr_8, nfactors = 3, fm = "ml", rotate = "oblimin", n.obs = nrow(datos_8))

# Mostrar cargas (ocultando < 0.30)
mostrar_efa_8 <- function(efa, titulo) {
  cat("\n", titulo, "\n")
  cargas <- as.data.frame(unclass(efa$loadings))
  cargas[abs(cargas) < 0.30] <- NA
  print(round(cargas, 3))
  cat("\nComunalidades:\n"); print(round(efa$communality, 3))
  cat("\nVarianza explicada:\n"); print(round(efa$Vaccounted, 3))
}

mostrar_efa_8(efa_8_1, "--- 1 FACTOR ---")
mostrar_efa_8(efa_8_2, "--- 2 FACTORES ---")
mostrar_efa_8(efa_8_3, "--- 3 FACTORES ---")

# 4. Asignación de ítems a factores (carga principal)
asignacion_8 <- data.frame(
  Item = items_8,
  Factor_2f = apply(as.data.frame(unclass(efa_8_2$loadings)), 1, 
                    function(x) colnames(efa_8_2$loadings)[which.max(abs(x))]),
  Carga_2f = apply(as.data.frame(unclass(efa_8_2$loadings)), 1, 
                   function(x) max(abs(x), na.rm = TRUE))
)
cat("\n--- Asignación de ítems en solución de 2 factores ---\n")
print(asignacion_8)

# Comparar con la estructura esperada
esperado_f1 <- c("EROS1", "EROS3", "EROS4", "EROS8", "EROS10")
esperado_f2 <- c("EROS2", "EROS5", "EROS9")

cat("\n--- Comparación con estructura esperada ---\n")
cat("Esperado F1 (Social):", paste(esperado_f1, collapse = ", "), "\n")
cat("Esperado F2 (Evitación):", paste(esperado_f2, collapse = ", "), "\n")

# Ver cuántos ítems coinciden
f1_af <- asignacion_8$Item[asignacion_8$Factor_2f == colnames(efa_8_2$loadings)[1]]
f2_af <- asignacion_8$Item[asignacion_8$Factor_2f == colnames(efa_8_2$loadings)[2]]

# Identificar si los factores están intercambiados
coincidencias_f1 <- sum(f1_af %in% esperado_f1)
coincidencias_f2 <- sum(f2_af %in% esperado_f2)

cat("\nCoincidencias con estructura esperada:\n")
cat("  Factor 1 (AFE) contiene", coincidencias_f1, "de 5 ítems esperados\n")
cat("  Factor 2 (AFE) contiene", coincidencias_f2, "de 3 ítems esperados\n")

if(coincidencias_f1 >= 4 && coincidencias_f2 >= 2) {
  cat("✅ La estructura de 2 factores se mantiene. Los factores pueden estar intercambiados.\n")
} else {
  cat("⚠️ La estructura de 2 factores no se reproduce claramente. Revisar.\n")
}

# Guardar resultados del AFE
write.csv(asignacion_8, "resultados/AFE_8_items_asignacion.csv", row.names = FALSE)

cat("\n✅ AFE con 8 ítems completado.\n")
cat("====================================================================\n")


# =====================================================================
# CFA Y ESEM CON 8 ÍTEMS (VERSIÓN CORREGIDA)
# =====================================================================
cat("\n====================================================================\n")
cat("CFA Y ESEM CON 8 ÍTEMS (SIN EROS6)\n")
cat("====================================================================\n")

# Definir ítems para la versión de 8 ítems
items_8 <- items_final[!items_final %in% c("EROS6")]
f1_items_8 <- c("EROS1", "EROS3", "EROS4", "EROS8", "EROS10")
f2_items_8 <- c("EROS2", "EROS5", "EROS9")
datos_8 <- df_items[, items_8]

cat("\n📌 Versión de 8 ítems:\n")
cat("  Factor 1 (Social):", paste(f1_items_8, collapse = ", "), "\n")
cat("  Factor 2 (Evitación):", paste(f2_items_8, collapse = ", "), "\n")

# ---------- 1. Fiabilidad del Factor 2 (3 ítems) ----------
cat("\n========================================\n")
cat("FIABILIDAD DEL FACTOR 2 (3 ÍTEMS)\n")
cat("========================================\n")

alpha_f2_8 <- psych::alpha(datos_8[, f2_items_8], check.keys = TRUE)
poly_f2_8 <- psych::polychoric(datos_8[, f2_items_8])$rho
omega_f2_8 <- tryCatch(
  psych::omega(poly_f2_8, nfactors = 1, plot = FALSE)$omega.tot,
  error = function(e) NA
)

cat("\nAlfa de Cronbach (Factor 2):", round(alpha_f2_8$total$raw_alpha, 3))
cat("\nOmega policórico (Factor 2):", round(omega_f2_8, 3))
cat("\n\n--- Comparación con versión de 9 ítems ---\n")
cat("  Versión 9 ítems: Alfa = 0.674, Omega = 0.759\n")
cat("  Versión 8 ítems: Alfa =", round(alpha_f2_8$total$raw_alpha, 3),
    ", Omega =", round(omega_f2_8, 3), "\n")

# ---------- 2. Función robusta para extraer índices de ajuste ----------
extraer_fit_robusto <- function(fit) {
  if(is.null(fit) || !lavaan::lavInspect(fit, "converged")) {
    return(c(CFI = NA, TLI = NA, RMSEA = NA, SRMR = NA))
  }
  # Probar diferentes nombres de índices
  posibles <- c("cfi", "cfi.robust", "cfi.scaled", "cfi.robust.scaled")
  for(p in posibles) {
    val <- tryCatch(fitMeasures(fit, p), error = function(e) NA)
    if(!is.na(val) && is.numeric(val)) { cfi <- val; break }
  }
  posibles <- c("tli", "tli.robust", "tli.scaled", "tli.robust.scaled")
  for(p in posibles) {
    val <- tryCatch(fitMeasures(fit, p), error = function(e) NA)
    if(!is.na(val) && is.numeric(val)) { tli <- val; break }
  }
  posibles <- c("rmsea", "rmsea.robust", "rmsea.scaled", "rmsea.robust.scaled")
  for(p in posibles) {
    val <- tryCatch(fitMeasures(fit, p), error = function(e) NA)
    if(!is.na(val) && is.numeric(val)) { rmsea <- val; break }
  }
  srmr <- tryCatch(fitMeasures(fit, "srmr"), error = function(e) NA)
  if(is.na(srmr)) srmr <- tryCatch(fitMeasures(fit, "srmr_b"), error = function(e) NA)
  return(c(CFI = cfi, TLI = tli, RMSEA = rmsea, SRMR = srmr))
}

# ---------- 3. CFA de 2 factores con 8 ítems ----------
cat("\n========================================\n")
cat("CFA DE 2 FACTORES (8 ÍTEMS)\n")
cat("========================================\n")

modelo_cfa_8 <- '
  F1 =~ EROS1 + EROS3 + EROS4 + EROS8 + EROS10
  F2 =~ EROS2 + EROS5 + EROS9
  F1 ~~ F2
'

fit_cfa_8 <- cfa(modelo_cfa_8, data = datos_8, ordered = items_8,
                 estimator = "WLSMV", std.lv = TRUE)

if(!is.null(fit_cfa_8) && lavaan::lavInspect(fit_cfa_8, "converged")) {
  cat("✅ CFA convergió.\n")
  indices_cfa_8 <- extraer_fit_robusto(fit_cfa_8)
  cat("\n--- Índices de ajuste (CFA 8 ítems) ---\n")
  print(round(indices_cfa_8, 3))
} else {
  cat("⚠️ El CFA de 8 ítems no convergió.\n")
  indices_cfa_8 <- c(CFI = NA, TLI = NA, RMSEA = NA, SRMR = NA)
}

# ---------- 4. ESEM de 2 factores con 8 ítems ----------
cat("\n========================================\n")
cat("ESEM DE 2 FACTORES (8 ÍTEMS)\n")
cat("========================================\n")

modelo_esem_8 <- '
  efa("block1")*F1 + efa("block1")*F2 =~
    EROS1 + EROS2 + EROS3 + EROS4 + EROS5 + EROS8 + EROS9 + EROS10
'

fit_esem_8 <- tryCatch({
  cfa(modelo_esem_8, data = datos_8, ordered = items_8,
      estimator = "WLSMV", rotation = "geomin", std.lv = TRUE)
}, error = function(e) NULL)

if(!is.null(fit_esem_8) && lavaan::lavInspect(fit_esem_8, "converged")) {
  cat("✅ ESEM convergió.\n")
  indices_esem_8 <- extraer_fit_robusto(fit_esem_8)
  cat("\n--- Índices de ajuste (ESEM 8 ítems) ---\n")
  print(round(indices_esem_8, 3))
  
  # Mostrar cargas factoriales
  cat("\n--- Cargas factoriales (ESEM 8 ítems) ---\n")
  cargas_esem_8 <- standardizedSolution(fit_esem_8)
  cargas_esem_8 <- cargas_esem_8[cargas_esem_8$op == "=~", c("lhs", "rhs", "est.std")]
  cargas_esem_8$est.std <- round(cargas_esem_8$est.std, 3)
  # Reordenar para mejor lectura
  cargas_esem_8 <- cargas_esem_8[order(cargas_esem_8$rhs), ]
  print(cargas_esem_8, row.names = FALSE)
} else {
  cat("⚠️ El ESEM de 8 ítems no convergió.\n")
  indices_esem_8 <- c(CFI = NA, TLI = NA, RMSEA = NA, SRMR = NA)
}

# ---------- 5. Tabla comparativa con modelos previos ----------
cat("\n========================================\n")
cat("COMPARACIÓN DE MODELOS (9 vs 8 ítems)\n")
cat("========================================\n")

# Recuperar índices del modelo de 9 ítems
if(exists("ind_esem") && !is.na(ind_esem["cfi"])) {
  cfi_9 <- ind_esem["cfi"]
  tli_9 <- ind_esem["tli"]
  rmsea_9 <- ind_esem["rmsea"]
  srmr_9 <- ind_esem["srmr"]
  nombre_9 <- "ESEM 9 ítems"
} else if(exists("ind_final") && !is.na(ind_final["cfi"])) {
  cfi_9 <- ind_final["cfi"]
  tli_9 <- ind_final["tli"]
  rmsea_9 <- ind_final["rmsea"]
  srmr_9 <- ind_final["srmr"]
  nombre_9 <- "CFA 9 ítems"
} else {
  cfi_9 <- NA; tli_9 <- NA; rmsea_9 <- NA; srmr_9 <- NA
  nombre_9 <- "9 ítems (no disponible)"
}

# Renombrar los índices para que coincidan con los nombres esperados
names(indices_cfa_8) <- c("CFI", "TLI", "RMSEA", "SRMR")
names(indices_esem_8) <- c("CFI", "TLI", "RMSEA", "SRMR")

tabla_comparativa <- data.frame(
  Modelo = c(nombre_9, "CFA 8 ítems", "ESEM 8 ítems"),
  CFI = round(c(cfi_9, indices_cfa_8["CFI"], indices_esem_8["CFI"]), 3),
  TLI = round(c(tli_9, indices_cfa_8["TLI"], indices_esem_8["TLI"]), 3),
  RMSEA = round(c(rmsea_9, indices_cfa_8["RMSEA"], indices_esem_8["RMSEA"]), 3),
  SRMR = round(c(srmr_9, indices_cfa_8["SRMR"], indices_esem_8["SRMR"]), 3)
)
print(tabla_comparativa)

# ---------- 6. Interpretación y recomendación final ----------
cat("\n========================================\n")
cat("INTERPRETACIÓN Y RECOMENDACIÓN\n")
cat("========================================\n")

# Comparar CFI
if(!is.na(indices_esem_8["CFI"]) && indices_esem_8["CFI"] > cfi_9 + 0.01) {
  cat("✅ El ESEM de 8 ítems mejora el CFI (", 
      round(cfi_9, 3), " → ", round(indices_esem_8["CFI"], 3), ").\n")
  cat("   Recomendación: ADOPTAR la versión de 8 ítems.\n")
} else if(!is.na(indices_cfa_8["CFI"]) && indices_cfa_8["CFI"] > cfi_9 + 0.01) {
  cat("✅ El CFA de 8 ítems mejora el CFI (", 
      round(cfi_9, 3), " → ", round(indices_cfa_8["CFI"], 3), ").\n")
  cat("   Recomendación: ADOPTAR la versión de 8 ítems.\n")
} else {
  cat("⚠️ El modelo de 8 ítems no mejora sustancialmente el CFI.\n")
  cat("   Pero EROS6 tiene muy baja discriminación IRT (a = 0.425).\n")
  cat("   Recomendación: ELIMINAR EROS6 por razones psicométricas.\n")
}

# Evaluar el Factor 2
if(alpha_f2_8$total$raw_alpha >= 0.70) {
  cat("\n✅ El Factor 2 con 3 ítems tiene alfa ≥ 0.70 (", 
      round(alpha_f2_8$total$raw_alpha, 3), "). Es aceptable.\n")
} else {
  cat("\n⚠️ El Factor 2 con 3 ítems tiene alfa < 0.70 (", 
      round(alpha_f2_8$total$raw_alpha, 3), ").\n")
  cat("   → Se recomienda AÑADIR MÁS ÍTEMS al Factor 2 en futuras versiones.\n")
}

# Resumen final de la versión EROS-8
cat("\n📌 RESUMEN DE LA VERSIÓN EROS-8:\n")
cat("  • Nº ítems: 8 (EROS1,2,3,4,5,8,9,10)\n")
cat("  • Estructura: 2 factores correlacionados\n")
cat("    - Factor 1 (Social): 5 ítems (α = 0.811, ω = 0.874)\n")
cat("    - Factor 2 (Evitación): 3 ítems (α =", round(alpha_f2_8$total$raw_alpha, 3), 
    ", ω =", round(omega_f2_8, 3), ")\n")
if(!is.na(indices_esem_8["CFI"])) {
  cat("  • Ajuste ESEM: CFI =", round(indices_esem_8["CFI"], 3), 
      ", RMSEA =", round(indices_esem_8["RMSEA"], 3), 
      ", SRMR =", round(indices_esem_8["SRMR"], 3), "\n")
}

cat("\n✅ Análisis de 8 ítems completado.\n")
cat("====================================================================\n")

# =====================================================================
# ANÁLISIS DE SEGUNDO ORDEN Y BIFACTOR (para 8, 9 o 10 ítems)
# =====================================================================

# Función principal para realizar los análisis
analizar_estructura_superior <- function(datos_items, n_items_label, 
                                         n_factores = 2, 
                                         rotacion = "oblimin") {
  
  cat("\n====================================================================\n")
  cat("ANÁLISIS HIGHER-ORDER Y BIFACTOR (", n_items_label, ")\n", sep = "")
  cat("====================================================================\n")
  
  # ---------- 1. Matriz de correlaciones ----------
  poly_corr <- tryCatch(
    psych::polychoric(datos_items)$rho,
    error = function(e) {
      cat("⚠️ Error en polychoric:", conditionMessage(e), "\n")
      return(cor(datos_items, use = "pairwise.complete.obs"))
    }
  )
  rownames(poly_corr) <- colnames(poly_corr) <- names(datos_items)
  
  # ---------- 2. AFE con 2 factores (para referencia) ----------
  cat("\n--- AFE con 2 factores (rotación", rotacion, ") ---\n")
  efa_2f <- psych::fa(poly_corr, nfactors = n_factores, 
                      fm = "ml", rotate = rotacion, n.obs = nrow(datos_items))
  
  # Cargas
  cargas_efa <- as.data.frame(unclass(efa_2f$loadings))
  cat("\nCargas factoriales (AFE):\n")
  print(round(cargas_efa, 3))
  
  # Correlación entre factores
  if(!is.null(efa_2f$Phi)) {
    cor_factores <- efa_2f$Phi[1,2]
  } else {
    cor_factores <- cor(efa_2f$scores)[1,2]
  }
  cat("\nCorrelación entre factores:", round(cor_factores, 3), "\n")
  
  # ---------- 3. Análisis de segundo orden (Schmid-Leiman) ----------
  cat("\n--- 3. Análisis de segundo orden (Schmid-Leiman) ---\n")
  sl_model <- tryCatch({
    psych::schmid(poly_corr, nfactors = n_factores, 
                  fm = "ml", rotate = rotacion, n.obs = nrow(datos_items))
  }, error = function(e) {
    cat("⚠️ Error en Schmid-Leiman:", conditionMessage(e), "\n")
    return(NULL)
  })
  
  if(!is.null(sl_model)) {
    sl_cargas <- as.data.frame(unclass(sl_model$sl))
    # Renombrar columnas
    colnames(sl_cargas)[1:3] <- c("g_General", paste0("F", 1:n_factores, "_Especifico"))
    sl_cargas[abs(sl_cargas) < 0.30] <- NA
    cat("\nCargas Schmid-Leiman (g = General, F = Específicos):\n")
    print(round(sl_cargas, 3))
  }
  
  # ---------- 4. Análisis Bifactor exploratorio ----------
  cat("\n--- 4. Análisis Bifactor exploratorio ---\n")
  bifactor_model <- tryCatch({
    psych::bifactor(poly_corr, nfactors = n_factores, 
                    fm = "ml", rotate = rotacion, n.obs = nrow(datos_items))
  }, error = function(e) {
    cat("⚠️ Error en Bifactor:", conditionMessage(e), "\n")
    return(NULL)
  })
  
  if(!is.null(bifactor_model)) {
    bi_cargas <- as.data.frame(unclass(bifactor_model$loadings))
    # Si tiene menos de 3 columnas, agregar nombres
    if(ncol(bi_cargas) >= 3) {
      colnames(bi_cargas) <- c("g_General", paste0("F", 1:(ncol(bi_cargas)-1), "_Grupo"))
    } else {
      colnames(bi_cargas) <- c("g_General", "F1_Grupo")
    }
    bi_cargas[abs(bi_cargas) < 0.30] <- NA
    cat("\nCargas Bifactor (g = General, F = Grupo):\n")
    print(round(bi_cargas, 3))
  }
  
  # ---------- 5. Comparación de estructuras ----------
  cat("\n--- 5. Comparación de estructuras ---\n")
  
  if(!is.null(bifactor_model) && !is.null(efa_2f)) {
    # ECV (Explained Common Variance)
    var_general <- sum(bifactor_model$loadings[,1]^2)
    var_total_comun <- sum(bifactor_model$communality)
    ECV <- var_general / var_total_comun
    
    cat(sprintf("• ECV (Varianza explicada por factor general): %.1f%%\n", ECV * 100))
    
    # Veredicto basado en Reise et al. (2013)
    cat("\n📌 VEREDICTO:\n")
    if(ECV >= 0.60) {
      cat("❌ ECV ≥ 60%. La escala es esencialmente UNIDIMENSIONAL.\n")
      cat("   → Usar solo la puntuación total. Las subescalas aportan poco.\n")
    } else if(ECV >= 0.40 && ECV < 0.60) {
      cat("⚖️ ECV entre 40% y 60%. Estructura BIFACTORIAL clara.\n")
      cat("   → Reportar tanto puntuación total como subescalas.\n")
    } else {
      cat("✅ ECV < 40%. Estructura MULTIDIMENSIONAL clara.\n")
      cat("   → Usar subescalas por separado. La puntuación total es poco informativa.\n")
    }
    
    # Identificar ítems con cargas cruzadas (carga en general y en grupo similar)
    cat("\n📌 Ítems con carga dual (general ≈ grupo):\n")
    for(i in 1:nrow(bi_cargas)) {
      carga_g <- abs(bifactor_model$loadings[i, 1])
      carga_grupo <- max(abs(bifactor_model$loadings[i, -1]))
      if(abs(carga_g - carga_grupo) < 0.15 && carga_g > 0.30) {
        cat(sprintf("  ⚠️ %s: g=%.2f, grupo=%.2f\n", 
                    rownames(bi_cargas)[i], carga_g, carga_grupo))
      }
    }
  } else {
    cat("⚠️ No se pudo completar la comparación (faltan modelos).\n")
  }
  
  # ---------- 6. Tabla resumen de fiabilidad de los modelos ----------
  cat("\n--- 6. Resumen de fiabilidad (Alfa y Omega) ---\n")
  # Alfa total
  alpha_total <- psych::alpha(datos_items, check.keys = TRUE)$total$raw_alpha
  cat("  Alfa total:", round(alpha_total, 3), "\n")
  
  # Omega total (basado en la matriz policórica)
  omega_total <- tryCatch(
    psych::omega(poly_corr, nfactors = 1, plot = FALSE)$omega.tot,
    error = function(e) NA
  )
  if(!is.na(omega_total)) cat("  Omega total (policórico):", round(omega_total, 3), "\n")
  
  cat("\n✅ Análisis completado para", n_items_label, "\n")
  cat("====================================================================\n")
  
  # Devolver resultados relevantes
  return(list(
    n_items = n_items_label,
    efa = efa_2f,
    bifactor = bifactor_model,
    schmid = sl_model,
    ECV = if(!is.null(bifactor_model)) ECV else NA,
    alpha_total = alpha_total,
    omega_total = omega_total
  ))
}

# =====================================================================
# APLICAR A LAS DIFERENTES VERSIONES
# =====================================================================

# 1. Versión de 8 ítems (sin EROS6)
cat("\n========================================\n")
cat("ANÁLISIS CON 8 ÍTEMS (SIN EROS6)\n")
cat("========================================\n")
resultados_8 <- analizar_estructura_superior(
  datos_items = datos_8,
  n_items_label = "8 ítems (sin EROS6)",
  n_factores = 2,
  rotacion = "oblimin"
)

# 2. Versión de 9 ítems (original, con EROS6)
cat("\n========================================\n")
cat("ANÁLISIS CON 9 ÍTEMS (CON EROS6)\n")
cat("========================================\n")
datos_9 <- df_items[, items_final]
resultados_9 <- analizar_estructura_superior(
  datos_items = datos_9,
  n_items_label = "9 ítems (con EROS6)",
  n_factores = 2,
  rotacion = "oblimin"
)

# 3. Versión de 10 ítems (incluyendo P7, que habías eliminado)
# Si tienes P7 en tus datos, puedes incluirlo
if("EROS7" %in% names(df_items)) {
  cat("\n========================================\n")
  cat("ANÁLISIS CON 10 ÍTEMS (CON EROS6 + EROS7)\n")
  cat("========================================\n")
  items_10 <- c(items_final, "EROS7")
  datos_10 <- df_items[, items_10]
  resultados_10 <- analizar_estructura_superior(
    datos_items = datos_10,
    n_items_label = "10 ítems (con EROS6 y EROS7)",
    n_factores = 2,
    rotacion = "oblimin"
  )
} else {
  cat("\n⚠️ No se encontró EROS7 en los datos. Omitiendo versión de 10 ítems.\n")
}

# =====================================================================
# COMPARACIÓN FINAL ENTRE VERSIONES (Tabla resumen)
# =====================================================================
cat("\n====================================================================\n")
cat("COMPARACIÓN DE VERSIONES (8 vs 9 vs 10 ítems)\n")
cat("====================================================================\n")

tabla_resumen <- data.frame(
  Version = character(),
  N_items = integer(),
  Alfa_Total = numeric(),
  Omega_Total = numeric(),
  ECV = numeric(),
  Corr_Factores = numeric()
)

# Recopilar resultados
if(exists("resultados_8")) {
  tabla_resumen <- rbind(tabla_resumen, data.frame(
    Version = "8 ítems (sin EROS6)",
    N_items = 8,
    Alfa_Total = resultados_8$alpha_total,
    Omega_Total = resultados_8$omega_total,
    ECV = resultados_8$ECV,
    Corr_Factores = if(!is.null(resultados_8$efa$Phi)) resultados_8$efa$Phi[1,2] else NA
  ))
}

if(exists("resultados_9")) {
  tabla_resumen <- rbind(tabla_resumen, data.frame(
    Version = "9 ítems (con EROS6)",
    N_items = 9,
    Alfa_Total = resultados_9$alpha_total,
    Omega_Total = resultados_9$omega_total,
    ECV = resultados_9$ECV,
    Corr_Factores = if(!is.null(resultados_9$efa$Phi)) resultados_9$efa$Phi[1,2] else NA
  ))
}

if(exists("resultados_10")) {
  tabla_resumen <- rbind(tabla_resumen, data.frame(
    Version = "10 ítems (con EROS6 y EROS7)",
    N_items = 10,
    Alfa_Total = resultados_10$alpha_total,
    Omega_Total = resultados_10$omega_total,
    ECV = resultados_10$ECV,
    Corr_Factores = if(!is.null(resultados_10$efa$Phi)) resultados_10$efa$Phi[1,2] else NA
  ))
}

# Corregir tabla resumen (convertir Version a character y eliminar filas con NA)
tabla_resumen <- tabla_resumen[!is.na(tabla_resumen$Alfa_Total), ]
tabla_resumen$Version <- as.character(tabla_resumen$Version)

# Mostrar tabla corregida
cat("\n--- Tabla resumen de versiones ---\n")
print(tabla_resumen, row.names = FALSE)

# Interpretación final corregida
cat("\n📌 RECOMENDACIÓN FINAL:\n")
if(nrow(tabla_resumen) > 0) {
  # Mejor consistencia interna (Alfa más alto)
  mejor_alfa <- tabla_resumen[which.max(tabla_resumen$Alfa_Total), ]
  cat("  • Mejor consistencia interna (Alfa):", mejor_alfa$Version, 
      "(α =", round(mejor_alfa$Alfa_Total, 3), ")\n")
  
  # ECV más cercano a 0.50 (estructura balanceada)
  if(all(!is.na(tabla_resumen$ECV))) {
    mejor_ecv <- tabla_resumen[which.min(abs(tabla_resumen$ECV - 0.50)), ]
    cat("  • Estructura más balanceada (ECV ≈ 0.50):", mejor_ecv$Version,
        "(ECV =", round(mejor_ecv$ECV, 3), ")\n")
  }
}
cat("\n✅ Análisis de estructuras superiores completado.\n")
cat("====================================================================\n")

# =====================================================================
# BAREMOS Y PERCENTILES PARA LA VERSIÓN EROS-8
# =====================================================================
cat("\n====================================================================\n")
cat("BAREMOS Y PERCENTILES PARA EROS-8\n")
cat("====================================================================\n")

# Asegurar que df_completo tenga las puntuaciones de EROS-8
if(!"EROS8_Total" %in% names(df_completo)) {
  df_completo$EROS8_Total <- rowSums(datos_8, na.rm = TRUE)
}
if(!"EROS8_Factor1" %in% names(df_completo)) {
  df_completo$EROS8_Factor1 <- rowSums(datos_8[, f1_items_8], na.rm = TRUE)
}
if(!"EROS8_Factor2" %in% names(df_completo)) {
  df_completo$EROS8_Factor2 <- rowSums(datos_8[, f2_items_8], na.rm = TRUE)
}

# Función para calcular baremos completos
calcular_baremos_8 <- function(datos, columna, nombre) {
  vals <- datos[[columna]]
  vals <- vals[!is.na(vals)]
  if(length(vals) == 0) return(NULL)
  
  # Estadísticos
  stats <- data.frame(
    Medida = nombre,
    N = length(vals),
    Media = round(mean(vals), 2),
    SD = round(sd(vals), 2),
    Min = round(min(vals), 1),
    Max = round(max(vals), 1),
    Asimetria = round(psych::skew(vals), 3),
    Curtosis = round(psych::kurtosi(vals), 3)
  )
  
  # Percentiles
  p <- quantile(vals, probs = c(0.01, 0.05, 0.10, 0.20, 0.25, 0.30, 0.40, 
                                0.50, 0.60, 0.70, 0.75, 0.80, 0.90, 0.95, 0.99), na.rm = TRUE)
  p_df <- data.frame(
    Medida = nombre,
    P01 = round(p[1], 1),
    P05 = round(p[2], 1),
    P10 = round(p[3], 1),
    P20 = round(p[4], 1),
    P25 = round(p[5], 1),
    P30 = round(p[6], 1),
    P40 = round(p[7], 1),
    P50 = round(p[8], 1),
    P60 = round(p[9], 1),
    P70 = round(p[10], 1),
    P75 = round(p[11], 1),
    P80 = round(p[12], 1),
    P90 = round(p[13], 1),
    P95 = round(p[14], 1),
    P99 = round(p[15], 1)
  )
  
  return(list(stats = stats, percentiles = p_df))
}

# Calcular baremos
baremo_total_8 <- calcular_baremos_8(df_completo, "EROS8_Total", "EROS-8 Total")
baremo_f1_8 <- calcular_baremos_8(df_completo, "EROS8_Factor1", "Factor 1 (Social)")
baremo_f2_8 <- calcular_baremos_8(df_completo, "EROS8_Factor2", "Factor 2 (Evitación)")

# Tabla de estadísticos
tabla_estadisticos_8 <- rbind(
  baremo_total_8$stats,
  baremo_f1_8$stats,
  baremo_f2_8$stats
)
cat("\n--- Estadísticos descriptivos (EROS-8) ---\n")
print(tabla_estadisticos_8, row.names = FALSE)

# Tabla de percentiles
tabla_percentiles_8 <- rbind(
  baremo_total_8$percentiles,
  baremo_f1_8$percentiles,
  baremo_f2_8$percentiles
)
cat("\n--- Percentiles (EROS-8) ---\n")
print(tabla_percentiles_8, row.names = FALSE)

# Clasificación por niveles (P25 y P75)
niveles_8 <- data.frame(
  Medida = tabla_percentiles_8$Medida,
  Bajo = paste0("< ", tabla_percentiles_8$P25),
  Medio = paste0(tabla_percentiles_8$P25, " - ", tabla_percentiles_8$P75),
  Alto = paste0("> ", tabla_percentiles_8$P75)
)
cat("\n--- Clasificación por niveles (P25 y P75) ---\n")
print(niveles_8, row.names = FALSE)

# Guardar tablas
write.csv(tabla_estadisticos_8, "resultados/Baremos_EROS8_Estadisticos.csv", row.names = FALSE)
write.csv(tabla_percentiles_8, "resultados/Baremos_EROS8_Percentiles.csv", row.names = FALSE)
write.csv(niveles_8, "resultados/Baremos_EROS8_Niveles.csv", row.names = FALSE)

cat("\n✅ Baremos de EROS-8 guardados en 'resultados/'\n")
cat("====================================================================\n")

# =====================================================================
# IRT CON 8 ÍTEMS (VERSIÓN FINAL)
# =====================================================================
cat("\n====================================================================\n")
cat("IRT CON 8 ÍTEMS (EROS-8)\n")
cat("====================================================================\n")

if(!dir.exists("resultados_irt")) dir.create("resultados_irt")

# Ajustar modelo GRM con 8 ítems
grm_8 <- mirt(datos_8, model = 1, itemtype = "graded", verbose = FALSE)

# Parámetros
coef_8 <- coef(grm_8, IRTpars = TRUE, simplify = TRUE)$items
cat("\n--- Parámetros IRT (a = discriminación, b = dificultad) ---\n")
print(round(coef_8, 3))

# Información del test
theta_vals <- seq(-4, 4, length.out = 100)
test_info_8 <- testinfo(grm_8, Theta = theta_vals)
max_info_8 <- max(test_info_8)
theta_max_8 <- theta_vals[which.max(test_info_8)]

cat("\n--- Información del test ---\n")
cat("Máxima información:", round(max_info_8, 2), "en θ =", round(theta_max_8, 2), "\n")

# Fiabilidad marginal
marg_rel_8 <- marginal_rxx(grm_8)
cat("Fiabilidad marginal (IRT):", round(marg_rel_8, 3), "\n")

# Guardar
write.csv(round(coef_8, 3), "resultados_irt/Parametros_IRT_EROS8.csv")

cat("\n✅ IRT con 8 ítems completado.\n")
cat("====================================================================\n")

# =====================================================================
# VALIDEZ CONVERGENTE CON BADS (corregido)
# =====================================================================
cat("\n====================================================================\n")
cat("8. VALIDEZ CONVERGENTE CON BADS\n")
cat("====================================================================\n")

# Verificar que df_bads está cargado
if(!exists("df_bads") || is.null(df_bads)) {
  stop("❌ df_bads no está cargado. Asegúrate de que la hoja 'BADS' se cargó correctamente.")
}

# 1. Renombrar columnas de EROS en df_eros para evitar colisiones
# Creamos un vector de nuevos nombres para las columnas P1..P10
nombres_eros <- paste0("EROS_", 1:10)
# Renombramos solo las columnas P1..P10 en df_eros
idx_eros <- which(names(df_eros) %in% paste0("P", 1:10))
names(df_eros)[idx_eros] <- nombres_eros

cat("✓ Columnas de EROS renombradas en df_eros:\n")
print(names(df_eros)[idx_eros])

# 2. Unir datos por ID
if("ID" %in% names(df_eros) && "ID" %in% names(df_bads)) {
  df_completo <- merge(df_eros, df_bads, by = "ID")
  cat("✓ Datos unidos por 'ID'. Total de filas:", nrow(df_completo), "\n")
} else {
  stop("❌ No se encontró la columna 'ID' para unir las bases.")
}

# 3. Calcular puntuaciones EROS-8 (versión final validada)
# Ahora los nombres son EROS_1, EROS_2, ..., EROS_10
items_8 <- paste0("EROS_", c(1,2,3,4,5,8,9,10))
f1_8 <- paste0("EROS_", c(1,3,4,8,10))
f2_8 <- paste0("EROS_", c(2,5,9))

df_completo$EROS8_Total <- rowSums(df_completo[, items_8], na.rm = TRUE)
df_completo$EROS8_Factor1 <- rowSums(df_completo[, f1_8], na.rm = TRUE)
df_completo$EROS8_Factor2 <- rowSums(df_completo[, f2_8], na.rm = TRUE)

cat("\n✓ Puntuaciones EROS-8 calculadas:\n")
cat("  Total: rango", range(df_completo$EROS8_Total, na.rm = TRUE), "\n")
cat("  Factor 1: rango", range(df_completo$EROS8_Factor1, na.rm = TRUE), "\n")
cat("  Factor 2: rango", range(df_completo$EROS8_Factor2, na.rm = TRUE), "\n")

# 4. Identificar subescalas BADS (nombres exactos en df_bads)
bads_esperados <- c("Activacion", "Evitacion/Rumia", "Afectacion del trabajo", "Afectacion de la vida social")
# Buscar si existen en df_completo (deben estar porque vienen de df_bads)
bads_encontrados <- bads_esperados[bads_esperados %in% names(df_completo)]

if(length(bads_encontrados) == 0) {
  cat("⚠️ No se encontraron las subescalas de BADS. Mostrando nombres disponibles:\n")
  print(names(df_completo)[grep("Activacion|Evitacion|Afectacion", names(df_completo), ignore.case = TRUE)])
  stop("❌ Detener análisis: faltan variables BADS.")
}

cat("\n✓ Subescalas BADS encontradas:\n")
print(bads_encontrados)

# 5. Matriz de correlaciones EROS-8 vs BADS
vars_eros <- c("EROS8_Factor1", "EROS8_Factor2", "EROS8_Total")
vars_bads <- bads_encontrados

# Seleccionar y limpiar datos
datos_cor <- df_completo[, c(vars_eros, vars_bads)]
datos_cor <- na.omit(datos_cor)  # Eliminar casos incompletos

cat("\nDatos completos para correlaciones:", nrow(datos_cor), "casos\n")

if(nrow(datos_cor) > 10) {
  # Correlaciones de Pearson
  cor_eb <- cor(datos_cor, use = "pairwise.complete.obs")
  cor_eros_bads <- cor_eb[vars_eros, vars_bads, drop = FALSE]
  
  cat("\n========================================\n")
  cat("CORRELACIONES EROS-8 vs BADS\n")
  cat("========================================\n")
  print(round(cor_eros_bads, 3))
  
  # Pruebas de significancia (valores p)
  p_mat <- matrix(NA, nrow = length(vars_eros), ncol = length(vars_bads))
  rownames(p_mat) <- vars_eros
  colnames(p_mat) <- vars_bads
  for(i in seq_along(vars_eros)) {
    for(j in seq_along(vars_bads)) {
      test <- cor.test(datos_cor[, vars_eros[i]], datos_cor[, vars_bads[j]])
      p_mat[i, j] <- test$p.value
    }
  }
  cat("\n--- Valores p ---\n")
  print(round(p_mat, 4))
  
  # Guardar resultados en CSV
  if(!dir.exists("resultados_validez")) dir.create("resultados_validez")
  write.csv(round(cor_eros_bads, 3), "resultados_validez/Correlaciones_EROS_BADS.csv")
  write.csv(round(p_mat, 4), "resultados_validez/Correlaciones_EROS_BADS_pvalues.csv")
  
  # Heatmap (si corrplot está instalado)
  if(require(corrplot, quietly = TRUE)) {
    png("resultados_validez/Heatmap_EROS_BADS.png", width = 8, height = 6, units = "in", res = 300)
    corrplot(cor_eros_bads, method = "color", addCoef.col = "black", 
             tl.col = "black", tl.srt = 45, cl.cex = 0.8,
             title = "Correlaciones EROS-8 vs BADS", mar = c(0,0,2,0))
    dev.off()
    cat("✓ Heatmap guardado en 'resultados_validez/Heatmap_EROS_BADS.png'\n")
  } else {
    cat("⚠️ Paquete 'corrplot' no instalado. Instalar para generar gráfico.\n")
  }
  
  # =========================================
  # INTERPRETACIÓN AUTOMÁTICA DE LA VALIDEZ
  # =========================================
  cat("\n========================================\n")
  cat("INTERPRETACIÓN DE LA VALIDEZ CONVERGENTE\n")
  cat("========================================\n")
  
  # Buscar correlación con Activación (validez convergente esperada)
  act_idx <- grep("Activacion", vars_bads, ignore.case = TRUE)
  if(length(act_idx) > 0) {
    r_act_total <- cor_eros_bads["EROS8_Total", vars_bads[act_idx]]
    r_act_f1 <- cor_eros_bads["EROS8_Factor1", vars_bads[act_idx]]
    cat("\n• Correlación con Activación (BADS):\n")
    cat(sprintf("  Total: r = %.3f", r_act_total))
    cat(sprintf("\n  Factor 1: r = %.3f", r_act_f1))
    if(r_act_total > 0.30) {
      cat("\n  ✅ Validez convergente adecuada (r > 0.30).\n")
    } else if(r_act_total > 0.20) {
      cat("\n  ⚠️ Validez convergente marginal (r entre 0.20 y 0.30).\n")
    } else {
      cat("\n  ❌ Validez convergente baja (r < 0.20). Revisar.\n")
    }
  }
  
  # Buscar correlación con Evitación/Rumia (validez discriminante esperada)
  evi_idx <- grep("Evitacion", vars_bads, ignore.case = TRUE)
  if(length(evi_idx) > 0) {
    r_evi_total <- cor_eros_bads["EROS8_Total", vars_bads[evi_idx]]
    r_evi_f2 <- cor_eros_bads["EROS8_Factor2", vars_bads[evi_idx]]
    cat("\n• Correlación con Evitación/Rumia (BADS):\n")
    cat(sprintf("  Total: r = %.3f", r_evi_total))
    cat(sprintf("\n  Factor 2: r = %.3f", r_evi_f2))
    if(r_evi_total < -0.20) {
      cat("\n  ✅ Validez discriminante adecuada (r < -0.20).\n")
    } else if(r_evi_total < -0.10) {
      cat("\n  ⚠️ Validez discriminante marginal (r entre -0.20 y -0.10).\n")
    } else {
      cat("\n  ❌ Validez discriminante baja (r > -0.10). Revisar.\n")
    }
  }
  
  # Relación con Afectación del trabajo y vida social
  afec_idx <- grep("Afectacion", vars_bads, ignore.case = TRUE)
  if(length(afec_idx) > 0) {
    cat("\n• Correlación con Afectación (BADS):\n")
    for(idx in afec_idx) {
      r_total <- cor_eros_bads["EROS8_Total", vars_bads[idx]]
      cat(sprintf("  %s: r = %.3f\n", vars_bads[idx], r_total))
    }
    cat("  (Esperado: correlación negativa, pues mayor reforzamiento → menor afectación)\n")
  }
  
} else {
  cat("⚠️ No hay suficientes datos completos para calcular correlaciones (mínimo 10 casos).\n")
}

cat("\n✅ Análisis de validez convergente completado.\n")
cat("====================================================================\n")

# =====================================================================
# ANÁLISIS COMPLEMENTARIOS DE VALIDEZ (CORREGIDO PARA NOMBRES EROS_x)
# =====================================================================
cat("\n====================================================================\n")
cat("ANÁLISIS COMPLEMENTARIOS DE VALIDEZ\n")
cat("====================================================================\n")

# Cargar paquetes (si no están, instalarlos)
if(!require(ppcor)) install.packages("ppcor")
if(!require(ggplot2)) install.packages("ggplot2")
if(!require(ggpubr)) install.packages("ggpubr")
if(!require(qgraph)) install.packages("qgraph")
if(!require(corrplot)) install.packages("corrplot")
library(ppcor)
library(ggplot2)
library(ggpubr)
library(qgraph)
library(corrplot)

# Asegurar que df_completo existe
if(!exists("df_completo") || is.null(df_completo)) {
  stop("❌ df_completo no encontrado.")
}

# 0. IDENTIFICAR COLUMNAS CORRECTAS ----------------------------------------
# Mostrar primeros nombres para diagnóstico
cat("Columnas de df_completo (primeras 20):\n")
print(names(df_completo)[1:min(20, ncol(df_completo))])

# 0.1 Ítems de EROS: en tu df_completo se llaman EROS_1, EROS_2, ..., EROS_10
items_eros_8 <- c("EROS_1", "EROS_2", "EROS_3", "EROS_4", "EROS_5", 
                  "EROS_8", "EROS_9", "EROS_10")
# Verificar que existan
items_eros_8 <- items_eros_8[items_eros_8 %in% names(df_completo)]
if(length(items_eros_8) < 8) {
  cat("⚠️ No se encontraron todos los ítems de EROS-8. Buscando alternativas...\n")
  # Buscar columnas que empiecen con "EROS_"
  posibles <- grep("^EROS_[0-9]+$", names(df_completo), value = TRUE)
  cat("Columnas EROS disponibles:", paste(posibles, collapse = ", "), "\n")
  # Seleccionar las que correspondan a la versión de 8 (excluir EROS_6 y EROS_7)
  items_eros_8 <- intersect(c("EROS_1","EROS_2","EROS_3","EROS_4",
                              "EROS_5","EROS_6","EROS_7","EROS_8",
                              "EROS_9","EROS_10"), posibles)
  items_eros_8 <- items_eros_8[!items_eros_8 %in% c("EROS_6", "EROS_7")]
  if(length(items_eros_8) < 8) {
    stop("❌ No se pudieron identificar los ítems de EROS-8.")
  }
}
cat("✓ Ítems de EROS-8 encontrados:", paste(items_eros_8, collapse = ", "), "\n")

# 0.2 Ítems de BADS: en tu df_completo se llaman P1, P2, ..., P25 (sin sufijo)
items_bads <- paste0("P", 1:25)
items_bads <- items_bads[items_bads %in% names(df_completo)]
if(length(items_bads) < 25) {
  cat("⚠️ No se encontraron todos los ítems de BADS. Se usarán los disponibles.\n")
  cat("Ítems BADS encontrados:", paste(items_bads, collapse = ", "), "\n")
} else {
  cat("✓ Ítems de BADS encontrados:", length(items_bads), "\n")
}

# 0.3 Variables de BADS (factores) - ya están en df_completo
bads_vars <- c("Activacion", "Evitacion_Rumia", "Afectacion_trabajo", "Afectacion_social")
# Verificar que existan
bads_vars <- bads_vars[bads_vars %in% names(df_completo)]
if(length(bads_vars) < 4) {
  cat("⚠️ No se encontraron todas las variables de BADS. Usando las disponibles.\n")
  # Buscar nombres similares
  posibles_bads <- grep("Activacion|Evitacion|Afectacion", names(df_completo), value = TRUE)
  bads_vars <- posibles_bads
}
cat("✓ Variables BADS encontradas:", paste(bads_vars, collapse = ", "), "\n")

# 0.4 Asegurar puntuaciones EROS-8
if(!"EROS8_Total" %in% names(df_completo)) {
  df_completo$EROS8_Total <- rowSums(df_completo[, items_eros_8], na.rm = TRUE)
}
if(!"EROS8_Factor1" %in% names(df_completo)) {
  f1_8 <- c("EROS_1", "EROS_3", "EROS_4", "EROS_8", "EROS_10")
  f1_8 <- f1_8[f1_8 %in% names(df_completo)]
  df_completo$EROS8_Factor1 <- rowSums(df_completo[, f1_8], na.rm = TRUE)
}
if(!"EROS8_Factor2" %in% names(df_completo)) {
  f2_8 <- c("EROS_2", "EROS_5", "EROS_9")
  f2_8 <- f2_8[f2_8 %in% names(df_completo)]
  df_completo$EROS8_Factor2 <- rowSums(df_completo[, f2_8], na.rm = TRUE)
}

# 1. CORRELACIONES PARCIALES (CONTROL POR AQUIESCENCIA) ------------------
cat("\n========================================\n")
cat("1. CORRELACIONES PARCIALES (Control por Aquiescencia)\n")
cat("========================================\n")

# Calcular media de respuesta (aquiescencia) usando los 8 ítems de EROS
df_completo$Media_Respuesta <- rowMeans(df_completo[, items_eros_8], na.rm = TRUE)

# Función SEGURA: SIEMPRE devuelve un vector con nombres "estimate" y "p.value"
correlacion_parcial_segura <- function(df, var1, var2, control) {
  # Seleccionar casos completos
  datos <- df[complete.cases(df[[var1]], df[[var2]], df[[control]]), ]
  if(nrow(datos) < 10) {
    return(c(estimate = NA_real_, p.value = NA_real_))
  }
  # Intentar el modelo
  resultado <- tryCatch({
    mod1 <- lm(as.formula(paste(var1, "~", control)), data = datos)
    mod2 <- lm(as.formula(paste(var2, "~", control)), data = datos)
    cor_test <- cor.test(residuals(mod1), residuals(mod2), method = "pearson")
    c(estimate = cor_test$estimate, p.value = cor_test$p.value)
  }, error = function(e) {
    # En caso de error, devolver NA con nombres
    c(estimate = NA_real_, p.value = NA_real_)
  })
  # Asegurar que el resultado tenga nombres (por si acaso)
  if(is.null(names(resultado))) {
    names(resultado) <- c("estimate", "p.value")
  }
  return(resultado)
}

comb_eros <- c("EROS8_Total", "EROS8_Factor1", "EROS8_Factor2")
resultados_parciales <- data.frame(
  EROS = character(),
  BADS = character(),
  r_parcial = numeric(),
  p = numeric(),
  stringsAsFactors = FALSE
)

for(eros_var in comb_eros) {
  for(bads_var in bads_vars) {
    res <- correlacion_parcial_segura(df_completo, eros_var, bads_var, "Media_Respuesta")
    # Si res no tiene nombres o tiene longitud incorrecta, forzar
    if(!is.numeric(res) || length(res) != 2 || is.null(names(res))) {
      res <- c(estimate = NA_real_, p.value = NA_real_)
    }
    # Extraer valores asegurando que existen
    est <- if("estimate" %in% names(res)) res["estimate"] else NA_real_
    pval <- if("p.value" %in% names(res)) res["p.value"] else NA_real_
    resultados_parciales <- rbind(resultados_parciales, data.frame(
      EROS = eros_var,
      BADS = bads_var,
      r_parcial = round(est, 3),
      p = round(pval, 4),
      stringsAsFactors = FALSE
    ))
  }
}

cat("\n--- Correlaciones parciales (controlando por aquiescencia) ---\n")
print(resultados_parciales)
write.csv(resultados_parciales, "resultados_validez/Correlaciones_Parciales_EROS_BADS.csv", row.names = FALSE)

# 2. MATRIZ DE CORRELACIONES ÍTEM A ÍTEM (EROS-8 vs BADS) ---------------
cat("\n========================================\n")
cat("2. MATRIZ DE CORRELACIONES ÍTEM A ÍTEM\n")
cat("========================================\n")

if(length(items_eros_8) >= 4 && length(items_bads) >= 4) {
  datos_item <- df_completo[, c(items_eros_8, items_bads)]
  datos_item <- na.omit(datos_item)
  
  if(nrow(datos_item) >= 10) {
    cor_items <- cor(datos_item, use = "pairwise.complete.obs")
    cor_eros_bads_items <- cor_items[items_eros_8, items_bads, drop = FALSE]
    
    cat("\nDimensiones de la matriz:", nrow(cor_eros_bads_items), "x", ncol(cor_eros_bads_items), "\n")
    write.csv(round(cor_eros_bads_items, 3), 
              "resultados_validez/Correlaciones_Item_Item_EROS_BADS.csv")
    
    # Heatmap (limitado a 25 ítems BADS)
    if(ncol(cor_eros_bads_items) <= 30) {
      png("resultados_validez/Heatmap_Item_Item_EROS_BADS.png", 
          width = 14, height = 8, units = "in", res = 300)
      corrplot(cor_eros_bads_items, 
               method = "color", 
               tl.col = "black", 
               tl.cex = 0.6,
               cl.cex = 0.8,
               title = "Correlaciones ítem a ítem: EROS-8 vs BADS",
               mar = c(0,0,2,0))
      dev.off()
      cat("✓ Heatmap guardado.\n")
    }
  } else {
    cat("⚠️ Datos insuficientes para matriz ítem a ítem.\n")
  }
}

# 3. CORRELACIONES DE ÍTEMS DE EROS CON FACTORES BADS --------------------
cat("\n========================================\n")
cat("3. CORRELACIONES DE ÍTEMS DE EROS CON FACTORES BADS\n")
cat("========================================\n")

cor_items_factores <- data.frame(
  Item = items_eros_8,
  stringsAsFactors = FALSE
)
# Añadir columnas para cada factor BADS
for(bads_var in bads_vars) {
  cor_items_factores[[bads_var]] <- NA_real_
}

for(i in seq_along(items_eros_8)) {
  item <- items_eros_8[i]
  for(bads_var in bads_vars) {
    cor_items_factores[i, bads_var] <- cor(df_completo[[item]], 
                                           df_completo[[bads_var]], 
                                           use = "pairwise.complete.obs")
  }
}
# Redondear
cor_items_factores[, -1] <- round(cor_items_factores[, -1], 3)
cat("\nCorrelaciones de cada ítem de EROS-8 con factores BADS:\n")
print(cor_items_factores)
write.csv(cor_items_factores, "resultados_validez/Correlaciones_Items_EROS_Factores_BADS.csv", row.names = FALSE)

# 4. REGRESIONES MÚLTIPLES -----------------------------------------------
cat("\n========================================\n")
cat("4. REGRESIONES MÚLTIPLES\n")
cat("========================================\n")

predictores <- c("EROS8_Factor1", "EROS8_Factor2")
if("Edad.x" %in% names(df_completo)) predictores <- c(predictores, "Edad.x")
if("Sexo.x" %in% names(df_completo)) predictores <- c(predictores, "Sexo.x")

for(bads_var in bads_vars) {
  if(sum(!is.na(df_completo[[bads_var]])) < 10) next
  formula_text <- paste(bads_var, "~", paste(predictores, collapse = " + "))
  modelo <- lm(as.formula(formula_text), data = df_completo)
  cat("\n--- Variable dependiente:", bads_var, "---\n")
  print(summary(modelo))
}

# 5. COMPARACIÓN DE GRUPOS EXTREMOS (TERCILES) ---------------------------
cat("\n========================================\n")
cat("5. COMPARACIÓN DE GRUPOS EXTREMOS\n")
cat("========================================\n")

df_completo$Grupo_EROS <- cut(df_completo$EROS8_Total, 
                              breaks = quantile(df_completo$EROS8_Total, 
                                                probs = c(0, 0.33, 0.67, 1), 
                                                na.rm = TRUE),
                              labels = c("Bajo", "Medio", "Alto"),
                              include.lowest = TRUE)

tabla_medias <- data.frame()
for(bads_var in bads_vars) {
  if(sum(!is.na(df_completo[[bads_var]])) < 10) next
  medias <- tapply(df_completo[[bads_var]], df_completo$Grupo_EROS, mean, na.rm = TRUE)
  dss <- tapply(df_completo[[bads_var]], df_completo$Grupo_EROS, sd, na.rm = TRUE)
  ns <- tapply(df_completo[[bads_var]], df_completo$Grupo_EROS, function(x) sum(!is.na(x)))
  df_medias <- data.frame(
    BADS = bads_var,
    Grupo = names(medias),
    Media = round(medias, 2),
    SD = round(dss, 2),
    N = ns
  )
  tabla_medias <- rbind(tabla_medias, df_medias)
  anova_res <- aov(as.formula(paste(bads_var, "~ Grupo_EROS")), data = df_completo)
  cat("\n--- ANOVA para", bads_var, "---\n")
  print(summary(anova_res))
  if(!is.na(summary(anova_res)[[1]][["Pr(>F)"]][1]) && 
     summary(anova_res)[[1]][["Pr(>F)"]][1] < 0.05) {
    tukey <- TukeyHSD(anova_res)
    cat("  Post-hoc Tukey:\n")
    print(tukey)
  }
}

# Gráfico de barras
if(nrow(tabla_medias) > 0) {
  p_bar <- ggplot(tabla_medias, aes(x = Grupo, y = Media, fill = Grupo)) +
    geom_bar(stat = "identity", position = position_dodge()) +
    geom_errorbar(aes(ymin = Media - SD, ymax = Media + SD), width = 0.2) +
    facet_wrap(~ BADS, scales = "free_y") +
    labs(title = "Puntuaciones BADS según nivel de EROS-8 (Terciles)",
         x = "Nivel de EROS-8 Total", y = "Media de BADS") +
    theme_minimal() +
    theme(legend.position = "none")
  print(p_bar)
  ggsave("resultados_validez/Comparacion_Grupos_EROS_BADS.png", p_bar, width = 10, height = 6)
  cat("✓ Gráfico guardado.\n")
}

# 6. ANÁLISIS DE RED (opcional) -----------------------------------------
cat("\n========================================\n")
cat("6. ANÁLISIS DE RED\n")
cat("========================================\n")

vars_red <- c(items_eros_8, bads_vars)
datos_red <- df_completo[, vars_red]
datos_red <- na.omit(datos_red)

if(nrow(datos_red) > 20) {
  tryCatch({
    cov_mat <- cov(datos_red, use = "pairwise.complete.obs")
    inv_cov <- solve(cov_mat)
    pcor_mat <- -cov2cor(inv_cov)
    diag(pcor_mat) <- 0
    colnames(pcor_mat) <- rownames(pcor_mat) <- colnames(datos_red)
    
    grupos <- c(rep("EROS", length(items_eros_8)), rep("BADS", length(bads_vars)))
    
    png("resultados_validez/Red_EROS_BADS.png", width = 10, height = 8, units = "in", res = 300)
    qgraph(pcor_mat, 
           layout = "spring", 
           groups = factor(grupos),
           color = c("#4CAF50", "#2196F3"),
           labels = colnames(pcor_mat),
           label.cex = 0.7,
           threshold = 0.10,
           legend = TRUE,
           title = "Red de correlaciones parciales EROS-8 vs BADS")
    dev.off()
    cat("✓ Red guardada.\n")
  }, error = function(e) {
    cat("⚠️ No se pudo calcular la red. Usando correlaciones de Pearson.\n")
    cor_red <- cor(datos_red, use = "pairwise.complete.obs")
    grupos <- c(rep("EROS", length(items_eros_8)), rep("BADS", length(bads_vars)))
    png("resultados_validez/Red_EROS_BADS_Pearson.png", width = 10, height = 8, units = "in", res = 300)
    qgraph(cor_red, layout = "spring", 
           groups = factor(grupos),
           color = c("#4CAF50", "#2196F3"),
           labels = colnames(cor_red),
           label.cex = 0.7,
           threshold = 0.15,
           legend = TRUE,
           title = "Correlaciones de Pearson EROS-8 vs BADS")
    dev.off()
    cat("✓ Red (Pearson) guardada.\n")
  })
} else {
  cat("⚠️ Datos insuficientes para análisis de red.\n")
}

cat("\n✅ Análisis complementarios completados.\n")
cat("====================================================================\n")

# Abrir la imagen en el visor predeterminado del sistema
browseURL("resultados_validez/Red_EROS_BADS.png")
# Mostrar la matriz de correlaciones parciales (si existe)
if(exists("pcor_mat")) {
  print(round(pcor_mat, 3))
}

# O la matriz de Pearson (fallback)
if(exists("cor_red")) {
  print(round(cor_red, 3))
}

if(exists("pcor_mat")) {
  write.csv(pcor_mat, "resultados_validez/Coeficientes_Red_Parciales.csv")
}

# Usar los mismos datos que para la red (ítems EROS-8 + factores BADS)
vars_red <- c(items_eros_8, bads_vars)
datos_red <- na.omit(df_completo[, vars_red])

# Calcular matriz de correlaciones parciales (controlando por el resto de variables)
cov_mat <- cov(datos_red)
inv_cov <- solve(cov_mat)
pcor_mat <- -cov2cor(inv_cov)
diag(pcor_mat) <- 0
rownames(pcor_mat) <- colnames(pcor_mat) <- colnames(datos_red)

# Mostrar los coeficientes (redondeados a 3 decimales)
print(round(pcor_mat, 3))

# Guardar en CSV (para tu informe o tabla suplementaria)
write.csv(round(pcor_mat, 3), "resultados_validez/Coeficientes_Red_Parciales.csv")

# ----------------------------------------------------------------------
# EXPORTACIÓN DE RESULTADOS
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("13. EXPORTACIÓN DE RESULTADOS\n")
cat("====================================================================\n")

# Crear carpetas de salida
if(!dir.exists("resultados")) dir.create("resultados")
if(!dir.exists("graficos")) dir.create("graficos")

# Guardar objetos principales
save(fit_final, file = "resultados/Modelo_Final_CFA.RData")
save(grm_total, file = "resultados/Modelo_IRT.RData")

# Tablas CSV
write.csv(item_stats, "resultados/Estadisticos_Items.csv", row.names = FALSE)
write.csv(cargas, "resultados/Cargas_Factoriales.csv", row.names = FALSE)
write.csv(resumen_afc, "resultados/Indices_Ajuste_AFC.csv", row.names = FALSE)

# Dataset final con puntuaciones
write.csv(df_completo, "resultados/Dataset_Completo_Con_Puntuaciones.csv", row.names = FALSE)

cat("\n✅ Resultados guardados en carpetas 'resultados/' y 'graficos/'\n")

# ----------------------------------------------------------------------
# 14. REPORTE FINAL EN CONSOLA
# ----------------------------------------------------------------------
cat("\n====================================================================\n")
cat("14. REPORTE FINAL - VALIDACIÓN EROS\n")
cat("====================================================================\n")
cat("\nEstructura final: 2 factores correlacionados")
cat("\nÍtems por factor:")
cat("\n  Factor1:", paste(f1_items, collapse = ", "))
cat("\n  Factor2:", paste(f2_items, collapse = ", "))
cat("\nÍtems eliminados: EROS7")
cat("\nFiabilidad:")
cat("\n  Alfa total:", round(alpha_total$total$raw_alpha, 3))
cat("\n  Omega total:", round(omega_total$omega.tot, 3))
cat("\n  Omega Factor1:", round(omega_cfa["Factor1"], 3))
cat("\n  Omega Factor2:", round(omega_cfa["Factor2"], 3))
cat("\nValidez discriminante: Fornell-Larcker", 
    ifelse(sqrt_ave_f1 > abs(correlacion_factores) && sqrt_ave_f2 > abs(correlacion_factores), "CUMPLIDO", "NO CUMPLIDO"))
cat("\nCorrelación con BADS (total):", if(exists("cor_eros_bads")) round(cor_eros_bads["EROS_Total", "BADS_Total"], 3) else "N/A")
cat("\n\n🎯 VALIDACIÓN COMPLETA FINALIZADA\n")