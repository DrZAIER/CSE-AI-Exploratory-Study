# =============================================================================
# run_all.R
# Reproduce every descriptive statistic, test, table and figure from the
# supplied SPSS dataset.
#
# Usage (from the project root):
#   source("run_all.R")
#
# The script stops with an informative error if the raw data, required
# variables or expected observations are missing.
# =============================================================================

project_root <- normalizePath(".")
raw_file <- file.path(project_root, "data", "raw", "Sans titre3.sav")
if (!file.exists(raw_file)) {
  stop("Raw data not found at data/raw/Sans titre3.sav. ",
       "Run run_all.R from the project root.")
}

dir.create("logs", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/figures", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/results", recursive = TRUE, showWarnings = FALSE)

log_file <- file.path("logs", paste0("run_all_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".log"))
sink(log_file, split = TRUE)
on.exit(sink(), add = TRUE)

cat("=============================================================================\n")
cat("CSE ChatGPT Arabic expert evaluation: full reanalysis\n")
cat("Started:", format(Sys.time()), "\n")
cat("Project root:", project_root, "\n")
cat("R version:", R.version.string, "\n")
cat("=============================================================================\n\n")

set.seed(20261126)
options(stringsAsFactors = FALSE)

scripts <- c(
  "analysis/00_import_validate.R",
  "analysis/01_data_cleaning.R",
  "analysis/02_descriptive_analysis.R",
  "analysis/03_comparative_analysis.R",
  "analysis/04_reliability_analysis.R",
  "analysis/03b_reproduction_check.R",
  "analysis/05_sensitivity_analysis.R",
  "analysis/06_tables_figures.R"
)

for (s in scripts) {
  if (!file.exists(s)) stop("Analysis script not found: ", s)
  cat("\n=============================================================================\n")
  cat("Sourcing:", s, "\n")
  cat("=============================================================================\n")
  source(s, echo = FALSE, local = FALSE)
}

# ---------------------------------------------------------------------------
# Optional: estimate response-body length from the submitted PDF text layer.
# This requires Python and PyMuPDF; it does not modify the source PDF.
# ---------------------------------------------------------------------------
if (file.exists("Manuscript_anonymous.pdf") && nzchar(Sys.which("python"))) {
  cat("\nEstimating response-body length from Appendix 4 (Python/PyMuPDF)...\n")
  wc_out <- tryCatch(
    system2("python", "analysis/word_counts.py", stdout = TRUE, stderr = TRUE),
    error = function(e) paste("Word-count extraction failed:", conditionMessage(e))
  )
  cat(wc_out, sep = "\n")
  source("analysis/06b_response_length_table.R", echo = FALSE, local = FALSE)
} else {
  message("Skipping response-length estimation: Manuscript_anonymous.pdf or Python not available.")
}

# ---------------------------------------------------------------------------
# Manifest and reproducibility record
# ---------------------------------------------------------------------------
cat("\n=============================================================================\n")
cat("Writing run manifest\n")
cat("=============================================================================\n")

manifest_files <- c(
  "data/raw/Sans titre3.sav",
  list.files("analysis", pattern = "\\.R$", full.names = TRUE, recursive = TRUE),
  list.files("outputs/tables", pattern = "\\.csv$", full.names = TRUE),
  list.files("outputs/figures", pattern = "\\.(pdf|png)$", full.names = TRUE),
  list.files("outputs/results", pattern = "\\.(csv|txt)$", full.names = TRUE)
)
manifest <- data.frame(
  file = manifest_files,
  md5 = unname(tools::md5sum(manifest_files)),
  size_bytes = file.info(manifest_files)$size,
  stringsAsFactors = FALSE
)
readr::write_csv(manifest, "outputs/results/run_manifest.csv")

writeLines(capture.output(sessionInfo()), "outputs/results/session_info.txt")

# Package versions table
si <- sessionInfo()
pkg <- do.call(rbind, lapply(c(si$otherPkgs, si$loadedOnly), function(p) {
  data.frame(package = p$Package, version = p$Version, stringsAsFactors = FALSE)
}))
readr::write_csv(pkg, "outputs/results/package_versions.csv")

# Reproduction summary
if (file.exists("outputs/results/reproduction_check.csv")) {
  repro <- readr::read_csv("outputs/results/reproduction_check.csv", show_col_types = FALSE)
  cat("\nReproduction audit: ", sum(repro$match), " of ", nrow(repro),
      " values match the submitted manuscript within rounding.\n", sep = "")
  if (any(!repro$match)) {
    print(repro[!repro$match, ])
  }
}

cat("\nFinished:", format(Sys.time()), "\n")
cat("Log file:", log_file, "\n")
cat("=============================================================================\n")
