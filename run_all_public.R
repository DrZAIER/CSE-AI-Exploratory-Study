# =============================================================================
# run_all_public.R
# Reproduce all statistical results from the de-identified long-format dataset.
#
# This is the public-release workflow. It starts from
# data/processed/scores_long.csv (560 dimension-level ratings) and does not
# require the original SPSS file or the private evaluator characteristics.
#
# Usage (from the repository root):
#   source("run_all_public.R")
# =============================================================================

project_root <- normalizePath(".")
if (!file.exists("data/processed/scores_long.csv")) {
  stop("De-identified dataset not found at data/processed/scores_long.csv. ",
       "Run run_all_public.R from the repository root.")
}

dir.create("logs", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/figures", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/results", recursive = TRUE, showWarnings = FALSE)

log_file <- file.path("logs", paste0("run_all_public_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".log"))
sink(log_file, split = TRUE)

cat("Public reanalysis of the CSE ChatGPT Arabic expert evaluation\n")
cat("Started:", format(Sys.time()), "\n")
cat("R version:", R.version.string, "\n\n")

set.seed(20261126)

scripts <- c(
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
  cat("\nSourcing:", s, "\n")
  source(s, echo = FALSE, local = FALSE)
}

writeLines(capture.output(sessionInfo()), "outputs/results/session_info_public.txt")

manifest_files <- c(
  "data/processed/scores_long.csv",
  list.files("analysis", pattern = "\\.R$", full.names = TRUE, recursive = TRUE),
  list.files("outputs/tables", pattern = "\\.csv$", full.names = TRUE),
  list.files("outputs/figures", pattern = "\\.(pdf|png)$", full.names = TRUE),
  list.files("outputs/results", pattern = "\\.csv$", full.names = TRUE)
)
manifest <- data.frame(
  file = manifest_files,
  md5 = unname(tools::md5sum(manifest_files)),
  size_bytes = file.info(manifest_files)$size,
  stringsAsFactors = FALSE
)
readr::write_csv(manifest, "outputs/results/run_manifest_public.csv")

cat("\nFinished:", format(Sys.time()), "\n")
while (sink.number() > 0) sink()
cat("Log file:", log_file, "\n")
