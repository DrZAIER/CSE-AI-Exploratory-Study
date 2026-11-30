# =============================================================================
# 05_sensitivity_analysis.R
# Leave-one-rater-out, leave-one-question-out, standardised and rank-based
# agreement analyses.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
})

source("analysis/R/functions.R")

response_scores <- readr::read_csv("data/processed/response_scores.csv", show_col_types = FALSE) %>%
  mutate(condition = factor(condition, levels = c("A", "B")),
         question = factor(question), rater = factor(rater))
analysis_long <- readr::read_csv("data/processed/analysis_long.csv", show_col_types = FALSE) %>%
  mutate(dimension = factor(dimension, levels = c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")))

# ---------------------------------------------------------------------------
# Helper functions
# ---------------------------------------------------------------------------
question_means <- function(dat) {
  dat %>%
    group_by(question, condition) %>%
    summarise(value = mean(total), .groups = "drop") %>%
    tidyr::pivot_wider(id_cols = question, names_from = condition, values_from = value) %>%
    arrange(question)
}
evaluator_means <- function(dat) {
  dat %>%
    group_by(rater, condition) %>%
    summarise(value = mean(total), .groups = "drop") %>%
    tidyr::pivot_wider(id_cols = rater, names_from = condition, values_from = value) %>%
    arrange(rater)
}

# ---------------------------------------------------------------------------
# Leave-one-rater-out
# ---------------------------------------------------------------------------
lor <- lapply(levels(response_scores$rater), function(r) {
  d <- response_scores %>% filter(rater != r)
  q <- question_means(d)
  e <- evaluator_means(d)
  qs <- paired_summary(q$A, q$B, label = paste("Excluding", r), B = 10000, seed = 20261126)
  es <- paired_summary(e$A, e$B, label = paste("Excluding", r), B = 10000, seed = 20261126)
  bind_rows(
    qs %>% mutate(analysis = "Question-level (n=8)", excluded = r),
    es %>% mutate(analysis = "Evaluator-level (n=6)", excluded = r)
  )
}) %>% bind_rows()
readr::write_csv(lor, "outputs/results/leave_one_rater_out.csv")

# ---------------------------------------------------------------------------
# Leave-one-question-out
# ---------------------------------------------------------------------------
loq <- lapply(levels(response_scores$question), function(q) {
  d <- response_scores %>% filter(question != q)
  qm <- question_means(d)
  em <- evaluator_means(d)
  qs <- paired_summary(qm$A, qm$B, label = paste("Excluding", q), B = 10000, seed = 20261126)
  es <- paired_summary(em$A, em$B, label = paste("Excluding", q), B = 10000, seed = 20261126)
  bind_rows(
    qs %>% mutate(analysis = "Question-level (n=7)", excluded = q),
    es %>% mutate(analysis = "Evaluator-level (n=7)", excluded = q)
  )
}) %>% bind_rows()
readr::write_csv(loq, "outputs/results/leave_one_question_out.csv")

# ---------------------------------------------------------------------------
# Standardised and rank-based agreement
# ---------------------------------------------------------------------------
# Within-rater z-scores remove differences in rater severity (scale use).
resp_z <- response_scores %>%
  group_by(rater_id) %>%
  mutate(total_z = as.numeric(scale(total))) %>%
  ungroup()

wide_z <- resp_z %>%
  select(response_id, rater_id, total_z) %>%
  tidyr::pivot_wider(id_cols = response_id, names_from = rater_id, values_from = total_z) %>%
  arrange(response_id)
mat_z <- as.matrix(wide_z[, -1])

# Within-rater ranks preserve only the ordering of the 16 responses.
resp_rank <- response_scores %>%
  group_by(rater_id) %>%
  mutate(total_rank = rank(total, ties.method = "average")) %>%
  ungroup()
wide_rank <- resp_rank %>%
  select(response_id, rater_id, total_rank) %>%
  tidyr::pivot_wider(id_cols = response_id, names_from = rater_id, values_from = total_rank) %>%
  arrange(response_id)
mat_rank <- as.matrix(wide_rank[, -1])

agreement_alt <- bind_rows(
  icc_2way(mat_z) %>% mutate(transformation = "Within-rater z-scores"),
  icc_2way(mat_rank) %>% mutate(transformation = "Within-rater ranks")
) %>% filter(type %in% c("Single_random_raters", "Average_random_raters"))
readr::write_csv(agreement_alt, "outputs/results/agreement_standardised_ranked.csv")

kw_z <- kendall_w(mat_z) %>% mutate(transformation = "Within-rater z-scores")
kw_rank <- kendall_w(mat_rank) %>% mutate(transformation = "Within-rater ranks")
readr::write_csv(bind_rows(kw_z, kw_rank), "outputs/results/kendall_w_standardised_ranked.csv")

# ---------------------------------------------------------------------------
# Influence on the overall mean difference
# ---------------------------------------------------------------------------
overall_q <- question_means(response_scores)
overall_e <- evaluator_means(response_scores)
full_q <- mean(overall_q$B - overall_q$A)
full_e <- mean(overall_e$B - overall_e$A)

influence <- bind_rows(
  lor %>%
    filter(analysis == "Question-level (n=8)") %>%
    transmute(excluded, analysis, mean_diff, change_vs_full = mean_diff - full_q),
  lor %>%
    filter(analysis == "Evaluator-level (n=6)") %>%
    transmute(excluded, analysis, mean_diff, change_vs_full = mean_diff - full_e),
  loq %>%
    filter(analysis == "Question-level (n=7)") %>%
    transmute(excluded, analysis, mean_diff, change_vs_full = mean_diff - full_q),
  loq %>%
    filter(analysis == "Evaluator-level (n=7)") %>%
    transmute(excluded, analysis, mean_diff, change_vs_full = mean_diff - full_e)
)
readr::write_csv(influence, "outputs/results/influence_analysis.csv")

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
sensitivity_summary <- bind_rows(
  data.frame(
    analysis = "Primary question-level (n=8)",
    mean_diff = full_q,
    median_diff = median(overall_q$B - overall_q$A),
    p_exact = exact_wilcox_paired(overall_q$A, overall_q$B)$p,
    r = rank_biserial(overall_q$A, overall_q$B)
  ),
  data.frame(
    analysis = "Secondary evaluator-level (n=7)",
    mean_diff = full_e,
    median_diff = median(overall_e$B - overall_e$A),
    p_exact = exact_wilcox_paired(overall_e$A, overall_e$B)$p,
    r = rank_biserial(overall_e$A, overall_e$B)
  ),
  lor %>%
    group_by(analysis) %>%
    summarise(
      mean_diff_min = min(mean_diff), mean_diff_max = max(mean_diff),
      p_min = min(p_exact), p_max = max(p_exact),
      r_min = min(r_rank_biserial), r_max = max(r_rank_biserial),
      .groups = "drop"
    ) %>%
    mutate(analysis = paste0("Leave-one-rater-out: ", analysis)) %>%
    rename(mean_diff = mean_diff_min) %>%
    mutate(mean_diff_max = mean_diff_max, p_exact = p_max, r = r_min) %>%
    select(analysis, mean_diff, mean_diff_max, p_exact, p_min, p_max, r, r_min, r_max)
)
readr::write_csv(sensitivity_summary, "outputs/results/sensitivity_summary.csv")

# Key numbers for the manuscript
key <- bind_rows(
  data.frame(quantity = "Primary question-level mean difference", value = full_q),
  data.frame(quantity = "Primary question-level exact p", value = exact_wilcox_paired(overall_q$A, overall_q$B)$p),
  data.frame(quantity = "Secondary evaluator-level mean difference", value = full_e),
  data.frame(quantity = "Secondary evaluator-level exact p", value = exact_wilcox_paired(overall_e$A, overall_e$B)$p),
  data.frame(quantity = "Leave-one-rater-out question-level mean difference min", value = min(lor$mean_diff[lor$analysis == "Question-level (n=8)"])),
  data.frame(quantity = "Leave-one-rater-out question-level mean difference max", value = max(lor$mean_diff[lor$analysis == "Question-level (n=8)"])),
  data.frame(quantity = "Leave-one-question-out evaluator-level mean difference min", value = min(loq$mean_diff[loq$analysis == "Evaluator-level (n=7)"])),
  data.frame(quantity = "Leave-one-question-out evaluator-level mean difference max", value = max(loq$mean_diff[loq$analysis == "Evaluator-level (n=7)"]))
)
readr::write_csv(key, "outputs/results/sensitivity_key_numbers.csv")

message("Sensitivity analysis complete: ", nrow(lor), " leave-one-rater-out rows; ",
        nrow(loq), " leave-one-question-out rows.")
