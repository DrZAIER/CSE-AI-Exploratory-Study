# =============================================================================
# 06_tables_figures.R
# Format manuscript tables and generate publication figures.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(scales)
})

source("analysis/R/functions.R")

primary <- readr::read_csv("outputs/results/primary_question_level_analysis.csv", show_col_types = FALSE)
secondary <- readr::read_csv("outputs/results/secondary_evaluator_level_analysis.csv", show_col_types = FALSE)
thematic <- readr::read_csv("outputs/results/thematic_comparisons.csv", show_col_types = FALSE)
response_scores <- readr::read_csv("data/processed/response_scores.csv", show_col_types = FALSE)
question_summary <- readr::read_csv("data/processed/question_summary.csv", show_col_types = FALSE)
evaluator_summary <- readr::read_csv("data/processed/evaluator_summary.csv", show_col_types = FALSE)
quality_bands <- readr::read_csv("outputs/results/quality_band_counts.csv", show_col_types = FALSE)
lor <- readr::read_csv("outputs/results/leave_one_rater_out.csv", show_col_types = FALSE)
loq <- readr::read_csv("outputs/results/leave_one_question_out.csv", show_col_types = FALSE)
mixed <- readr::read_csv("outputs/results/mixed_models.csv", show_col_types = FALSE)
per_dim_icc <- readr::read_csv("outputs/results/reliability_per_dimension.csv", show_col_types = FALSE)
reliability_sens <- readr::read_csv("outputs/results/reliability_sensitivity.csv", show_col_types = FALSE)
analysis_long <- readr::read_csv("data/processed/analysis_long.csv", show_col_types = FALSE)

# ---------------------------------------------------------------------------
# Table 3. Primary question-level analysis
# ---------------------------------------------------------------------------
primary_fmt <- primary %>%
  mutate(
    Scale = ifelse(scale == "Total (5-25)", "Total (/25)", "Dimension (/5)"),
    Indicator = dimension,
    A_median_iqr = sprintf("%.2f [%.2f-%.2f]", median_A, q1_A, q3_A),
    A_mean_sd = sprintf("%.2f (%.2f)", mean_A, sd_A),
    A_pct = ifelse(scale == "Total (5-25)", (median_A - 5) / 20 * 100, (median_A - 1) / 4 * 100),
    B_median_iqr = sprintf("%.2f [%.2f-%.2f]", median_B, q1_B, q3_B),
    B_mean_sd = sprintf("%.2f (%.2f)", mean_B, sd_B),
    B_pct = ifelse(scale == "Total (5-25)", (median_B - 5) / 20 * 100, (median_B - 1) / 4 * 100),
    A_pct = sprintf("%.1f", A_pct), B_pct = sprintf("%.1f", B_pct),
    Median_difference = sprintf("%+.2f", median_diff),
    Mean_difference_CI = sprintf("%+.2f [%+.2f, %+.2f]", mean_diff, mean_diff_ci_low, mean_diff_ci_high),
    Exact_p = fmt_p(p_exact),
    Rank_biserial_CI = sprintf("%+.2f [%+.2f, %+.2f]", r_rank_biserial, r_ci_low, r_ci_high),
    n_pairs = n_pairs
  ) %>%
  select(Scale, Indicator, n_pairs,
         `A median [IQR]` = A_median_iqr, `A median %` = A_pct, `A mean (SD)` = A_mean_sd,
         `B median [IQR]` = B_median_iqr, `B median %` = B_pct, `B mean (SD)` = B_mean_sd,
         `Median difference` = Median_difference, `Mean difference [95% CI]` = Mean_difference_CI,
         `Exact p` = Exact_p, `Rank-biserial r [95% CI]` = Rank_biserial_CI)
readr::write_csv(primary_fmt, "outputs/tables/Table3_overall_and_dimensions_primary.csv")

# Supplementary Table S1. Original evaluator-level analysis
secondary_fmt <- secondary %>%
  mutate(
    Scale = ifelse(scale == "Total (5-25)", "Total (/25)", "Dimension (/5)"),
    Indicator = dimension,
    A_median_iqr = sprintf("%.2f [%.2f-%.2f]", median_A, q1_A, q3_A),
    B_median_iqr = sprintf("%.2f [%.2f-%.2f]", median_B, q1_B, q3_B),
    Median_difference = sprintf("%+.2f", median_diff),
    Mean_difference_CI = sprintf("%+.2f [%+.2f, %+.2f]", mean_diff, mean_diff_ci_low, mean_diff_ci_high),
    Exact_p = fmt_p(p_exact),
    Rank_biserial_CI = sprintf("%+.2f [%+.2f, %+.2f]", r_rank_biserial, r_ci_low, r_ci_high)
  ) %>%
  select(Scale, Indicator, n_pairs,
         `A median [IQR]` = A_median_iqr, `B median [IQR]` = B_median_iqr,
         `Median difference` = Median_difference, `Mean difference [95% CI]` = Mean_difference_CI,
         `Exact p` = Exact_p, `Rank-biserial r [95% CI]` = Rank_biserial_CI)
readr::write_csv(secondary_fmt, "outputs/tables/TableS1_evaluator_level_original_approach.csv")

# ---------------------------------------------------------------------------
# Table 5. Thematic comparisons
# ---------------------------------------------------------------------------
thematic_fmt <- thematic %>%
  mutate(
    `A median [IQR]` = sprintf("%.1f [%.1f-%.1f]", median_A, q1_A, q3_A),
    `B median [IQR]` = sprintf("%.1f [%.1f-%.1f]", median_B, q1_B, q3_B),
    `Median difference` = sprintf("%+.1f", median_diff),
    `Mean difference [95% CI]` = sprintf("%+.1f [%+.1f, %+.1f]", mean_diff, mean_diff_ci_low, mean_diff_ci_high),
    `Exact p` = fmt_p(p_exact),
    `Rank-biserial r` = sprintf("%+.2f", r_rank_biserial),
    `Bonferroni p` = fmt_p(bonferroni_p),
    `Smallest attainable p` = fmt_p(min_attainable_p),
    `n pairs (non-zero)` = sprintf("%d (%d)", n_pairs, n_nonzero),
    `Exploratory status` = ifelse(threshold_attainable,
                                  "Exploratory; threshold attainable",
                                  "Exploratory; Bonferroni threshold unattainable")
  ) %>%
  select(Question = question_id, Domain = domain, `A median [IQR]`, `B median [IQR]`,
         `Median difference`, `Mean difference [95% CI]`, `Exact p`, `Rank-biserial r`,
         `Bonferroni p`, `Smallest attainable p`, `n pairs (non-zero)`, `Exploratory status`)
readr::write_csv(thematic_fmt, "outputs/tables/Table5_thematic_comparisons.csv")

# ---------------------------------------------------------------------------
# Supplementary tables
# ---------------------------------------------------------------------------
# S2: leave-one-out sensitivity
lor_fmt <- lor %>%
  mutate(`Mean difference [95% CI]` = sprintf("%+.2f [%+.2f, %+.2f]", mean_diff, mean_diff_ci_low, mean_diff_ci_high),
         `Exact p` = fmt_p(p_exact), `Rank-biserial r` = sprintf("%+.2f", r_rank_biserial)) %>%
  select(Excluded = excluded, Analysis = analysis, `n pairs` = n_pairs,
         `Mean difference [95% CI]`, `Exact p`, `Rank-biserial r`)
loq_fmt <- loq %>%
  mutate(`Mean difference [95% CI]` = sprintf("%+.2f [%+.2f, %+.2f]", mean_diff, mean_diff_ci_low, mean_diff_ci_high),
         `Exact p` = fmt_p(p_exact), `Rank-biserial r` = sprintf("%+.2f", r_rank_biserial)) %>%
  select(Excluded = excluded, Analysis = analysis, `n pairs` = n_pairs,
         `Mean difference [95% CI]`, `Exact p`, `Rank-biserial r`)
readr::write_csv(bind_rows(lor_fmt %>% mutate(Family = "Leave-one-rater-out"),
                           loq_fmt %>% mutate(Family = "Leave-one-question-out")),
                 "outputs/tables/TableS2_leave_one_out_sensitivity.csv")

# S3: mixed models
mixed_fmt <- mixed %>%
  mutate(`Estimate [95% CI]` = sprintf("%+.2f [%+.2f, %+.2f]", estimate, ci_low, ci_high),
         p = fmt_p(p), singular = ifelse(is.na(singular), NA, ifelse(singular, "Yes", "No"))) %>%
  select(Model = model, Term = term, `Estimate [95% CI]`, SE = se, df, t, p,
         N = nobs, `Singular fit` = singular, Converged = converged, Note = note)
readr::write_csv(mixed_fmt, "outputs/tables/TableS3_mixed_effects_models.csv")

# S4: per-dimension ICCs
per_dim_fmt <- per_dim_icc %>%
  filter(type %in% c("Single_random_raters", "Average_random_raters")) %>%
  mutate(`ICC [95% CI]` = sprintf("%.3f [%.3f, %.3f]", icc, ci_low, ci_high),
         Type = ifelse(type == "Single_random_raters", "ICC(2,1)", "ICC(2,k)")) %>%
  select(Dimension = dimension, Type, `ICC [95% CI]`, F, df1, df2, p)
readr::write_csv(per_dim_fmt, "outputs/tables/TableS4_per_dimension_icc.csv")

# S5: quality band distribution
readr::write_csv(quality_bands, "outputs/tables/TableS5_quality_band_distribution.csv")

# S6: response-level total score matrix
response_matrix <- response_scores %>%
  select(response_id, rater_id, total) %>%
  tidyr::pivot_wider(id_cols = response_id, names_from = rater_id, values_from = total) %>%
  arrange(response_id)
readr::write_csv(response_matrix, "outputs/tables/TableS6_response_level_total_scores.csv")

# S7: reliability sensitivity excluding each rater
rel_sens_fmt <- reliability_sens %>%
  mutate(across(c(alpha, icc21, icc2k, kendall_w), ~round(.x, 3))) %>%
  select(Excluded = excluded, `n raters` = n_raters, Alpha = alpha,
         `ICC(2,1)` = icc21, `ICC(2,k)` = icc2k, `Kendall W` = kendall_w)
readr::write_csv(rel_sens_fmt, "outputs/tables/TableS7_reliability_sensitivity.csv")

# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------
theme_set(theme_bw(base_size = 11) +
            theme(panel.grid.minor = element_blank(),
                  strip.background = element_rect(fill = "grey95", colour = NA)))

# Figure 1: question-level paired means
q_plot <- response_scores %>%
  group_by(question, question_id, condition) %>%
  summarise(mean_total = mean(total), .groups = "drop")

p1 <- ggplot(q_plot, aes(x = question_id, y = mean_total, group = question)) +
  geom_line(colour = "grey55", linewidth = 0.7) +
  geom_point(aes(fill = condition), shape = 21, size = 3.2, colour = "black", stroke = 0.4) +
  scale_fill_manual(values = c(A = "#4C72B0", B = "#DD8452"),
                    labels = c("A: question-only", "B: role-and-constraint"),
                    name = "Condition") +
  labs(x = "CSE question", y = "Mean total QAMAI score (5-25)",
       title = "Question-level paired means (n = 8 question pairs)") +
  coord_cartesian(ylim = c(5, 25))
ggsave("outputs/figures/Figure1_question_level_paired.png", p1, width = 7, height = 4.5, dpi = 300)
ggsave("outputs/figures/Figure1_question_level_paired.pdf", p1, width = 7, height = 4.5)

# Figure 2: evaluator-level paired means
e_plot <- response_scores %>%
  group_by(rater_id, condition) %>%
  summarise(mean_total = mean(total), .groups = "drop")

p2 <- ggplot(e_plot, aes(x = rater_id, y = mean_total, group = rater_id)) +
  geom_line(colour = "grey55", linewidth = 0.7) +
  geom_point(aes(fill = condition), shape = 21, size = 3.2, colour = "black", stroke = 0.4) +
  scale_fill_manual(values = c(A = "#4C72B0", B = "#DD8452"),
                    labels = c("A: question-only", "B: role-and-constraint"),
                    name = "Condition") +
  labs(x = "Evaluator", y = "Mean total QAMAI score across 8 questions (5-25)",
       title = "Evaluator-level paired means (n = 7 evaluators)") +
  coord_cartesian(ylim = c(5, 25))
ggsave("outputs/figures/Figure2_evaluator_level_paired.png", p2, width = 7, height = 4.5, dpi = 300)
ggsave("outputs/figures/Figure2_evaluator_level_paired.pdf", p2, width = 7, height = 4.5)

# Figure 3: dimension profile (question-level means with 95% CI)
dim_plot <- analysis_long %>%
  group_by(dimension, condition) %>%
  summarise(mean_score = mean(score), se = sd(score) / sqrt(n()), .groups = "drop") %>%
  mutate(dimension = factor(dimension, levels = c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")))

p3 <- ggplot(dim_plot, aes(x = dimension, y = mean_score, colour = condition, group = condition)) +
  geom_pointrange(aes(ymin = mean_score - 1.96 * se, ymax = mean_score + 1.96 * se),
                  position = position_dodge(width = 0.3), size = 0.5) +
  scale_colour_manual(values = c(A = "#4C72B0", B = "#DD8452"),
                      labels = c("A: question-only", "B: role-and-constraint"),
                      name = "Condition") +
  labs(x = NULL, y = "Mean dimension score (1-5)",
       title = "Dimension profile by condition (mean and 95% CI)") +
  coord_cartesian(ylim = c(1, 5)) +
  theme(axis.text.x = element_text(angle = 20, hjust = 1))
ggsave("outputs/figures/Figure3_dimension_profile.png", p3, width = 8, height = 4.8, dpi = 300)
ggsave("outputs/figures/Figure3_dimension_profile.pdf", p3, width = 8, height = 4.8)

# Figure 4: rater severity and spread
p4 <- ggplot(response_scores, aes(x = rater_id, y = total, fill = condition)) +
  geom_boxplot(outlier.shape = NA, alpha = 0.55, position = position_dodge(width = 0.8)) +
  geom_point(position = position_jitterdodge(jitter.width = 0.12, dodge.width = 0.8),
             size = 1.2, alpha = 0.7) +
  scale_fill_manual(values = c(A = "#4C72B0", B = "#DD8452"),
                    labels = c("A: question-only", "B: role-and-constraint"),
                    name = "Condition") +
  labs(x = "Evaluator", y = "Total QAMAI score per response (5-25)",
       title = "Distribution of total scores by evaluator and condition")
ggsave("outputs/figures/Figure4_rater_severity.png", p4, width = 8, height = 4.8, dpi = 300)
ggsave("outputs/figures/Figure4_rater_severity.pdf", p4, width = 8, height = 4.8)

# Figure 5: thematic differences forest plot
p5 <- thematic %>%
  mutate(question_id = factor(question_id, levels = rev(question_id)),
         sig_note = ifelse(p_exact < .05, "unadjusted p < .05", "unadjusted p >= .05")) %>%
  ggplot(aes(x = median_diff, y = question_id)) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_pointrange(aes(xmin = median_diff_ci_low, xmax = median_diff_ci_high, colour = sig_note),
                  size = 0.6) +
  scale_colour_manual(values = c("unadjusted p < .05" = "#C44E52",
                                 "unadjusted p >= .05" = "grey35"),
                      name = NULL) +
  labs(x = "Median paired difference in total QAMAI score (B - A; 95% bootstrap CI)",
       y = NULL,
       title = "Exploratory thematic comparisons (n = 7 raters per theme)") +
  theme(legend.position = "bottom")
ggsave("outputs/figures/Figure5_thematic_forest.png", p5, width = 7.5, height = 5, dpi = 300)
ggsave("outputs/figures/Figure5_thematic_forest.pdf", p5, width = 7.5, height = 5)

# Figure 6: leave-one-rater-out sensitivity
lor_plot <- lor %>%
  filter(analysis %in% c("Question-level (n=8)", "Evaluator-level (n=6)")) %>%
  mutate(analysis = factor(analysis, levels = c("Question-level (n=8)", "Evaluator-level (n=6)")))

p6 <- ggplot(lor_plot, aes(x = excluded, y = mean_diff, colour = analysis, group = analysis)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_line(position = position_dodge(width = 0.3)) +
  geom_point(position = position_dodge(width = 0.3), size = 2.2) +
  scale_colour_manual(values = c("Question-level (n=8)" = "#4C72B0",
                                 "Evaluator-level (n=6)" = "#DD8452"),
                      name = "Analysis") +
  labs(x = "Evaluator excluded", y = "Mean difference in total QAMAI score (B - A)",
       title = "Leave-one-rater-out sensitivity analysis")
ggsave("outputs/figures/Figure6_leave_one_rater_out.png", p6, width = 7.5, height = 4.8, dpi = 300)
ggsave("outputs/figures/Figure6_leave_one_rater_out.pdf", p6, width = 7.5, height = 4.8)

message("Tables and figures complete.")
