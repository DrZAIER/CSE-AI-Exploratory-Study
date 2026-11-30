# =============================================================================
# 06b_response_length_table.R
# Format the approximate response-length estimates as Supplementary Table S8.
# =============================================================================

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
})

if (!file.exists("outputs/results/response_length_estimates.csv")) {
  message("Response-length estimates not found; run analysis/word_counts.py first.")
} else {
  est <- readr::read_csv("outputs/results/response_length_estimates.csv", show_col_types = FALSE)
  summ <- readr::read_csv("outputs/results/response_length_summary.csv", show_col_types = FALSE)

  tab <- est %>%
    mutate(
      Condition = ifelse(condition == "A", "A: question-only", "B: role-and-constraint"),
      `Body tokens` = body_tokens,
      `Source-list tokens` = source_tokens,
      `Total Arabic tokens` = total_arab_tokens
    ) %>%
    select(Question = question, Condition, `Body tokens`, `Source-list tokens`, `Total Arabic tokens`)

  readr::write_csv(tab, "outputs/tables/TableS8_response_length_estimates.csv")
  readr::write_csv(summ, "outputs/tables/TableS8_response_length_summary.csv")
  message("Wrote Table S8 response-length estimates.")
}
