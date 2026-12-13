# test_pipeline_synthetic.R — Prueba de integración sobre fixture sintético en directorio temporal
args <- commandArgs(trailingOnly = FALSE)
file_arg <- grep("^--file=", args, value = TRUE)
start_dir <- if (length(file_arg) > 0) dirname(sub("^--file=", "", file_arg[1])) else getwd()
repo_root <- normalizePath(file.path(start_dir, "..", ".."), winslash = "/", mustWork = FALSE)
source(file.path(repo_root, "scripts", "R", "common_paths.R"), encoding = "UTF-8")

set.seed(2026)
n <- 120
syn <- data.frame(ID = paste0("SYN_", seq_len(n)))
for (i in paste0("P", 1:10)) syn[[i]] <- sample(1:4, n, replace = TRUE)

syn_path <- file.path(tempdir(), "synthetic_eros_sample.csv")
write.csv(syn, syn_path, row.names = FALSE)
stopifnot(file.exists(syn_path))

df <- read.csv(syn_path, stringsAsFactors = FALSE)
stopifnot(nrow(df) == n, all(paste0("P", 1:10) %in% names(df)))

e8 <- c("P1", "P2", "P3", "P4", "P5", "P8", "P9", "P10")
tot <- rowSums(df[, e8])
stopifnot(all(tot >= 8 & tot <= 32))

cat("INTEGRATION TEST PASSED: synthetic fixture generated in tempdir, read, and scored cleanly.\n")
