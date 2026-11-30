# =============================================================================
# 02_descriptive_analysis.R
# Descriptive statistics for the evaluator panel, overall scores, dimensions
# and the eight CSE themes. No inferential tests are performed here.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(stringr)
})

source("analysis/R/functions.R")

scores_long <- readr::read_csv("data/processed/analysis_long.csv", show_col_types = FALSE)
response_scores <- readr::read_csv("data/processed/response_scores.csv", show_col_types = FALSE)
question_summary <- readr::read_csv("data/processed/question_summary.csv", show_col_types = FALSE)
evaluator_summary <- readr::read_csv("data/processed/evaluator_summary.csv", show_col_types = FALSE)
has_private <- file.exists("data/processed/evaluator_characteristics_PRIVATE.csv")
if (has_private) {
  evaluator_characteristics <- readr::read_csv("data/processed/evaluator_characteristics_PRIVATE.csv", show_col_types = FALSE)
} else {
  evaluator_characteristics <- NULL
  message("Private evaluator characteristics not found; Table 1 will not be regenerated. ",
          "The precomputed Table 1 is retained in outputs/tables for the public release.")
}

# ---------------------------------------------------------------------------
# Table 1. Evaluator characteristics
# ---------------------------------------------------------------------------
fmt_n_pct <- function(n, total) sprintf("%d (%.1f%%)", n, n / total * 100)

n_total <- dplyr::n_distinct(scores_long$rater_id)

if (has_private) {

table1 <- bind_rows(
  data.frame(section = "Gender", category = "Men",
             value = fmt_n_pct(sum(evaluator_characteristics$sex == "Men"), n_total)),
  data.frame(section = "Gender", category = "Women",
             value = fmt_n_pct(sum(evaluator_characteristics$sex == "Women"), n_total)),
  data.frame(section = "Medical specialty", category = "Psychiatry",
             value = fmt_n_pct(sum(evaluator_characteristics$specialty == "Psychiatry"), n_total)),
  data.frame(section = "Medical specialty", category = "Urology",
             value = fmt_n_pct(sum(evaluator_characteristics$specialty == "Urology"), n_total)),
  data.frame(section = "Medical specialty", category = "Gynaecology",
             value = fmt_n_pct(sum(evaluator_characteristics$specialty == "Gynaecology"), n_total)),
  data.frame(section = "Clinical sexology experience (years)", category = "Median [IQR]",
             value = sprintf("%.1f [%.1f-%.1f]", median(evaluator_characteristics$experience_years),
                             quantile(evaluator_characteristics$experience_years, .25),
                             quantile(evaluator_characteristics$experience_years, .75))),
  data.frame(section = "Clinical sexology experience (years)", category = "Range",
             value = sprintf("%d-%d", min(evaluator_characteristics$experience_years),
                             max(evaluator_characteristics$experience_years))),
  data.frame(section = "Academic educator in clinical sexology", category = "Yes",
             value = fmt_n_pct(sum(evaluator_characteristics$educator == "Yes"), n_total)),
  data.frame(section = "Sexuality education practice with adolescents", category = "Yes",
             value = fmt_n_pct(sum(evaluator_characteristics$adolescent_practice == "Yes"), n_total)),
  data.frame(section = "AI use in sexology practice", category = "Never",
             value = fmt_n_pct(sum(evaluator_characteristics$ai_use == "Never"), n_total)),
  data.frame(section = "AI use in sexology practice", category = "Sometimes",
             value = fmt_n_pct(sum(evaluator_characteristics$ai_use == "Sometimes"), n_total)),
  data.frame(section = "AI use in sexology practice", category = "Often",
             value = fmt_n_pct(sum(evaluator_characteristics$ai_use == "Often"), n_total))
)
readr::write_csv(table1, "outputs/tables/Table1_evaluator_characteristics.csv")

# Blinding/impression item (separate from Table 1; descriptive process check)
blinding_counts <- evaluator_characteristics %>%
  count(blinding_impression) %>%
  mutate(percent = n / sum(n) * 100)
readr::write_csv(blinding_counts, "outputs/results/blinding_impression_counts.csv")

} # end private evaluator characteristics block

# ---------------------------------------------------------------------------
# Table 2. Overall QAMAI scores by evaluator
# ---------------------------------------------------------------------------
table2 <- evaluator_summary %>%
  mutate(
    condition = factor(condition, levels = c("A", "B")),
    mean_sd = sprintf("%.2f (%.2f)", mean_total, sd_total),
    median_iqr = sprintf("%.2f [%.2f-%.2f]", median_total, q1_total, q3_total),
    pct = sprintf("%.1f", mean_pct),
    band = as.character(quality_band)
  ) %>%
  select(Evaluator = rater_id, Condition = condition, Mean_SD = mean_sd,
         Median_IQR = median_iqr, Percent = pct, Band = band) %>%
  tidyr::pivot_wider(names_from = Condition,
                     values_from = c(Mean_SD, Median_IQR, Percent, Band),
                     names_glue = "{.value}_{Condition}") %>%
  select(Evaluator, Mean_SD_A, Median_IQR_A, Percent_A, Band_A,
         Mean_SD_B, Median_IQR_B, Percent_B, Band_B)

# Panel summary rows
panel_summary <- evaluator_summary %>%
  group_by(condition) %>%
  summarise(
    median_total = median(mean_total),
    q1 = quantile(mean_total, .25), q3 = quantile(mean_total, .75),
    min_total = min(mean_total), max_total = max(mean_total),
    mean_total = mean(mean_total), sd_total = sd(mean_total),
    .groups = "drop"
  ) %>%
  mutate(
    median_iqr = sprintf("%.2f [%.2f-%.2f]", median_total, q1, q3),
    range = sprintf("%.2f-%.2f", min_total, max_total),
    mean_sd = sprintf("%.2f (%.2f)", mean_total, sd_total)
  )

readr::write_csv(table2, "outputs/tables/Table2_overall_by_evaluator.csv")
readr::write_csv(panel_summary, "outputs/results/table2_panel_summary.csv")

# ---------------------------------------------------------------------------
# Table 4. Thematic descriptives
# ---------------------------------------------------------------------------
table4 <- question_summary %>%
  mutate(
    median_iqr = sprintf("%.1f [%.1f-%.1f]", median_total, q1_total, q3_total),
    mean_sd = sprintf("%.1f (%.1f)", mean_total, sd_total),
    pct = sprintf("%.1f", median_pct),
    band = as.character(quality_band)
  ) %>%
  select(Question = question_id, Domain = domain, Topic = core_topic, Age = age_tier,
         Condition = condition, Median_IQR = median_iqr, Mean_SD = mean_sd,
         Percent = pct, Band = band) %>%
  tidyr::pivot_wider(names_from = Condition,
                     values_from = c(Median_IQR, Mean_SD, Percent, Band),
                     names_glue = "{.value}_{Condition}") %>%
  select(Question, Domain, Topic, Age, Median_IQR_A, Mean_SD_A, Percent_A, Band_A,
         Median_IQR_B, Mean_SD_B, Percent_B, Band_B)
readr::write_csv(table4, "outputs/tables/Table4_thematic_descriptives.csv")

# ---------------------------------------------------------------------------
# Dimension descriptives (evaluator-level and question-level matrices)
# ---------------------------------------------------------------------------
dimension_desc <- scores_long %>%
  group_by(condition, dimension) %>%
  summarise(
    n_ratings = n(),
    mean_score = mean(score), sd_score = sd(score),
    median_score = median(score),
    q1 = quantile(score, .25), q3 = quantile(score, .75),
    mean_pct = mean((score - 1) / 4 * 100),
    .groups = "drop"
  ) %>%
  mutate(
    median_iqr = sprintf("%.2f [%.2f-%.2f]", median_score, q1, q3),
    mean_sd = sprintf("%.2f (%.2f)", mean_score, sd_score),
    pct = sprintf("%.1f", mean_pct)
  )
readr::write_csv(dimension_desc, "outputs/tables/TableS_dimension_descriptives_all_ratings.csv")

# Question-level dimension descriptives (n = 8 per condition)
dimension_q <- scores_long %>%
  group_by(question, condition, dimension) %>%
  summarise(mean_score = mean(score), .groups = "drop") %>%
  group_by(condition, dimension) %>%
  summarise(
    mean_of_question_means = mean(mean_score),
    sd_of_question_means = sd(mean_score),
    median_of_question_means = median(mean_score),
    q1 = quantile(mean_score, .25), q3 = quantile(mean_score, .75),
    .groups = "drop"
  ) %>%
  mutate(
    median_iqr = sprintf("%.2f [%.2f-%.2f]", median_of_question_means, q1, q3),
    mean_sd = sprintf("%.2f (%.2f)", mean_of_question_means, sd_of_question_means)
  )
readr::write_csv(dimension_q, "outputs/results/dimension_question_level_descriptives.csv")

# ---------------------------------------------------------------------------
# Quality-band distribution
# ---------------------------------------------------------------------------
quality_band_counts <- response_scores %>%
  count(condition, quality_band) %>%
  group_by(condition) %>%
  mutate(percent = n / sum(n) * 100) %>%
  ungroup()
readr::write_csv(quality_band_counts, "outputs/results/quality_band_counts.csv")

# ---------------------------------------------------------------------------
# Key descriptive numbers for the manuscript
# ---------------------------------------------------------------------------
key <- bind_rows(
  data.frame(quantity = "N evaluators", value = n_total),
  data.frame(quantity = "N questions", value = n_distinct(scores_long$question)),
  data.frame(quantity = "N generated responses", value = n_distinct(scores_long$response_id)),
  data.frame(quantity = "N dimension-level ratings", value = nrow(scores_long)),
  data.frame(quantity = "N response-level total scores", value = nrow(response_scores))
)
if (has_private) {
  key <- bind_rows(
    key,
    data.frame(quantity = "Median experience (years)", value = median(evaluator_characteristics$experience_years)),
    data.frame(quantity = "Q1 experience (years)", value = quantile(evaluator_characteristics$experience_years, .25)),
    data.frame(quantity = "Q3 experience (years)", value = quantile(evaluator_characteristics$experience_years, .75)),
    data.frame(quantity = "Minimum experience (years)", value = min(evaluator_characteristics$experience_years)),
    data.frame(quantity = "Maximum experience (years)", value = max(evaluator_characteristics$experience_years))
  )
}
readr::write_csv(key, "outputs/results/descriptive_key_numbers.csv")

message("Descriptive analysis complete.")
