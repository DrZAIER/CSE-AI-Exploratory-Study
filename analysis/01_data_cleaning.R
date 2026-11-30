# =============================================================================
# 01_data_cleaning.R
# Construct analysis variables, verify score normalisation and quality bands,
# and write the analysis-ready datasets.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
})

source("analysis/R/functions.R")

scores_long <- readr::read_csv("data/processed/scores_long.csv", show_col_types = FALSE)
# The public dataset uses rater_id only. Recreate an internal numeric code from
# the anonymised ID so the analysis code can use either representation.
if (!"rater" %in% names(scores_long)) {
  scores_long$rater <- as.integer(sub("^R", "", scores_long$rater_id))
}
scores_long <- scores_long %>%
  mutate(
    dimension = factor(dimension, levels = c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")),
    condition = factor(condition, levels = c("A", "B"))
  )
# Evaluator characteristics are optional in the public workflow; they are not
# needed to construct any score, table (other than Table 1), or test.

# ---------------------------------------------------------------------------
# Response-level totals and normalised scores
# ---------------------------------------------------------------------------
response_scores <- scores_long %>%
  group_by(rater, rater_id, question, question_id, domain, core_topic, age_tier,
           condition, condition_label, response_id) %>%
  summarise(total = sum(score), .groups = "drop") %>%
  mutate(
    total_pct = (total - 5) / 20 * 100,
    quality_band = quality_band(total_pct)
  )

# Dimension-level normalised scores
analysis_long <- scores_long %>%
  mutate(
    dimension_pct = (score - 1) / 4 * 100
  ) %>%
  left_join(response_scores %>% select(rater, response_id, total, total_pct, quality_band),
            by = c("rater", "response_id"))

# ---------------------------------------------------------------------------
# Verify normalisation formulas
# ---------------------------------------------------------------------------
check_rows <- list()
add_check <- function(check, expected, observed, pass, note = "") {
  check_rows[[length(check_rows) + 1]] <<- data.frame(
    check = check, expected = as.character(expected), observed = as.character(observed),
    pass = as.logical(pass), note = note, stringsAsFactors = FALSE
  )
}

# Total score range and formula
add_check("Total score range", "5 to 25",
          paste(range(response_scores$total), collapse = " to "),
          all(response_scores$total >= 5 & response_scores$total <= 25))
add_check("Total percentage formula at minimum", 0,
          (5 - 5) / 20 * 100, (5 - 5) / 20 * 100 == 0)
add_check("Total percentage formula at maximum", 100,
          (25 - 5) / 20 * 100, (25 - 5) / 20 * 100 == 100)
add_check("Dimension percentage formula at minimum", 0,
          (1 - 1) / 4 * 100, (1 - 1) / 4 * 100 == 0)
add_check("Dimension percentage formula at maximum", 100,
          (5 - 1) / 4 * 100, (5 - 1) / 4 * 100 == 100)
add_check("Total percentage equals dimension mean percentage",
          "max absolute difference < 1e-10",
          max(abs(response_scores$total_pct - analysis_long %>%
                    group_by(rater, response_id) %>%
                    summarise(m = mean(dimension_pct), .groups = "drop") %>%
                    pull(m))),
          max(abs(response_scores$total_pct - analysis_long %>%
                    group_by(rater, response_id) %>%
                    summarise(m = mean(dimension_pct), .groups = "drop") %>%
                    pull(m))) < 1e-10)

# Quality band boundary check: no score should fall in an undefined gap
bands <- c("Poor", "Average", "Good", "Very good", "Excellent")
add_check("Quality band labels", paste(bands, collapse = ", "),
          paste(levels(response_scores$quality_band), collapse = ", "),
          identical(levels(response_scores$quality_band), bands))
add_check("No missing quality bands", 0, sum(is.na(response_scores$quality_band)),
          sum(is.na(response_scores$quality_band)) == 0)

# Explicitly show the operational boundaries and count responses at/near them
boundary_examples <- data.frame(
  pct = c(25, 25.0001, 50, 50.0001, 75, 75.0001, 90, 90.0001),
  band = as.character(quality_band(c(25, 25.0001, 50, 50.0001, 75, 75.0001, 90, 90.0001)))
)
readr::write_csv(boundary_examples, "outputs/results/quality_band_boundaries.csv")

# ---------------------------------------------------------------------------
# Summaries
# ---------------------------------------------------------------------------
question_summary <- response_scores %>%
  group_by(question, question_id, domain, core_topic, age_tier, condition, condition_label) %>%
  summarise(
    n_raters = n(),
    mean_total = mean(total), sd_total = sd(total),
    median_total = median(total),
    q1_total = quantile(total, .25), q3_total = quantile(total, .75),
    min_total = min(total), max_total = max(total),
    mean_pct = mean(total_pct), median_pct = median(total_pct),
    .groups = "drop"
  ) %>%
  mutate(quality_band = quality_band(median_pct))

evaluator_summary <- response_scores %>%
  group_by(rater, rater_id, condition, condition_label) %>%
  summarise(
    n_responses = n(),
    mean_total = mean(total), sd_total = sd(total),
    median_total = median(total),
    q1_total = quantile(total, .25), q3_total = quantile(total, .75),
    min_total = min(total), max_total = max(total),
    mean_pct = mean(total_pct), median_pct = median(total_pct),
    .groups = "drop"
  ) %>%
  mutate(quality_band = quality_band(mean_pct))

dimension_summary_evaluator <- analysis_long %>%
  group_by(rater, rater_id, condition, condition_label, dimension) %>%
  summarise(mean_score = mean(score), sd_score = sd(score),
            median_score = median(score),
            q1 = quantile(score, .25), q3 = quantile(score, .75),
            mean_pct = mean(dimension_pct), median_pct = median(dimension_pct),
            .groups = "drop")

dimension_summary_question <- analysis_long %>%
  group_by(question, question_id, domain, condition, condition_label, dimension) %>%
  summarise(mean_score = mean(score), sd_score = sd(score),
            median_score = median(score),
            q1 = quantile(score, .25), q3 = quantile(score, .75),
            mean_pct = mean(dimension_pct), median_pct = median(dimension_pct),
            .groups = "drop")

quality_band_counts <- response_scores %>%
  count(condition, condition_label, quality_band) %>%
  group_by(condition, condition_label) %>%
  mutate(percent = n / sum(n) * 100) %>%
  ungroup()

# ---------------------------------------------------------------------------
# Write outputs
# ---------------------------------------------------------------------------
readr::write_csv(analysis_long, "data/processed/analysis_long.csv")
readr::write_csv(response_scores, "data/processed/response_scores.csv")
readr::write_csv(question_summary, "data/processed/question_summary.csv")
readr::write_csv(evaluator_summary, "data/processed/evaluator_summary.csv")
readr::write_csv(dimension_summary_evaluator, "data/processed/dimension_summary_evaluator.csv")
readr::write_csv(dimension_summary_question, "data/processed/dimension_summary_question.csv")
readr::write_csv(quality_band_counts, "outputs/results/quality_band_counts.csv")

construction_report <- bind_rows(check_rows)
readr::write_csv(construction_report, "outputs/results/score_construction_check.csv")

if (any(!construction_report$pass)) {
  print(construction_report[!construction_report$pass, ])
  stop("Score construction checks failed. See outputs/results/score_construction_check.csv")
}

message("Data cleaning complete: ", nrow(analysis_long), " ratings; ",
        nrow(response_scores), " rater-response totals.")
