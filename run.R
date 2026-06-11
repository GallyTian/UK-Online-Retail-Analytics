#!/usr/bin/env Rscript
# ──────────────────────────────────────────────────────────────────────
# UK Online Retail — Master Orchestration Script
#
# Usage:
#   Rscript run.R              # Render both CN + EN reports
#   Rscript run.R cn           # Chinese version only
#   Rscript run.R en           # English version only
#   Rscript run.R all          # Both versions (default)
#
# Output:
#   reports/output/retail_analysis_cn.html
#   reports/output/retail_analysis_en.html
# ──────────────────────────────────────────────────────────────────────

# Parse command-line argument
args <- commandArgs(trailingOnly = TRUE)
lang <- if (length(args) == 0) "all" else tolower(args[1])

if (!lang %in% c("all", "cn", "en")) {
  stop("Invalid argument. Use: 'cn', 'en', or 'all' (default)")
}

# Project root (where this script lives)
proj_root <- normalizePath(dirname(sys.frame(1)$ofile))
# Fallback if sourced interactively
if (is.na(proj_root)) proj_root <- getwd()

cat(sprintf("\n=== UK Online Retail Analytics — Render Pipeline ===\n"))
cat(sprintf("Project root : %s\n", proj_root))
cat(sprintf("Target       : %s\n\n", lang))

# Ensure required packages are available
required_pkgs <- c(
  "rmarkdown", "tidyverse", "ggplot2", "dplyr", "cowplot", "gridExtra",
  "knitr", "kableExtra", "scales", "corrplot", "viridis",
  "MASS", "sf", "rnaturalearth", "rnaturalearthdata",
  "ggrepel", "ggnewscale", "maps"
)

missing_pkgs <- required_pkgs[!required_pkgs %in% installed.packages()[, "Package"]]
if (length(missing_pkgs) > 0) {
  cat("Missing packages:", paste(missing_pkgs, collapse = ", "), "\n")
  cat("Install with: install.packages(missing_pkgs)\n")
  stop("Please install missing packages before running.")
}

# Source reusable functions
source_files <- list.files(
  file.path(proj_root, "src", "R"),
  pattern = "\\.R$", full.names = TRUE
)
for (f in source_files) source(f)
cat(sprintf("Loaded %d source file(s) from src/R/\n", length(source_files)))

# Render function
render_report <- function(lang_code, lang_name) {
  input_file  <- file.path(proj_root, "reports", lang_code,
                           paste0("retail_analysis_", lang_code, ".Rmd"))
  output_dir  <- file.path(proj_root, "reports", "output")
  output_file <- file.path(output_dir,
                           paste0("retail_analysis_", lang_code, ".html"))

  if (!file.exists(input_file)) {
    stop(sprintf("Input file not found: %s", input_file))
  }

  cat(sprintf("[%s] Rendering %s version...\n", lang_name, lang_code))
  cat(sprintf("  Input : %s\n", input_file))
  cat(sprintf("  Output: %s\n", output_file))

  rmarkdown::render(
    input       = input_file,
    output_dir  = output_dir,
    output_file = basename(output_file),
    quiet       = FALSE
  )

  cat(sprintf("[%s] Done.\n\n", lang_name))
}

# Execute
start_time <- Sys.time()

if (lang %in% c("all", "en")) {
  render_report("en", "English")
}
if (lang %in% c("all", "cn")) {
  render_report("cn", "Chinese")
}

elapsed <- difftime(Sys.time(), start_time, units = "secs")
cat(sprintf("=== All done in %.1f seconds ===\n", as.numeric(elapsed)))
