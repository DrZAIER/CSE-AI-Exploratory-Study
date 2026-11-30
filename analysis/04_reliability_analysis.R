# =============================================================================
# 04_reliability_analysis.R
# Cronbach's alpha, two-way ICCs, Kendall's W, variance components and
# leave-one-rater-out reliability sensitivity analyses.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(psych)
  library(irr)
})

source("analysis/R/functions.R")

analysis_long <- readr::read_csv("data/processed/analysis_long.csv", show_col_types = FALSE) %>%
  mutate(dimension = factor(dimension, levels = c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")))
response_scores <- readr::read_csv("data/processed/response_scores.csv", show_col_types = FALSE)

dims <- c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")

# ---------------------------------------------------------------------------
# Matrices
# ---------------------------------------------------------------------------
# A. 16 responses x 7 raters, total QAMAI scores (ICC matrix)
wide_total <- response_scores %>%
  select(response_id, rater_id, total) %>%
  tidyr::pivot_wider(id_cols = response_id, names_from = rater_id, values_from = total) %>%
  arrange(response_id)
mat_total <- as.matrix(wide_total[, -1])
rownames(mat_total) <- wide_total$response_id

# B. 112 rater-response vectors x 5 dimensions (alpha matrix)
alpha_mat <- analysis_long %>%
  select(rater_id, response_id, dimension, score) %>%
  tidyr::pivot_wider(id_cols = c(rater_id, response_id), names_from = dimension, values_from = score) %>%
  arrange(rater_id, response_id)
mat_alpha <- as.data.frame(alpha_mat[, dims])
rownames(mat_alpha) <- paste(alpha_mat$rater_id, alpha_mat$response_id, sep = "_")

# ---------------------------------------------------------------------------
# Alpha
# ---------------------------------------------------------------------------
alpha_res <- cronbach_alpha(mat_alpha)
a <- suppressWarnings(psych::alpha(mat_alpha, check.keys = FALSE))
item_stats <- a$item.stats
item_stats$item <- rownames(item_stats)
alpha_drop <- a$alpha.drop
alpha_drop$item <- rownames(alpha_drop)
readr::write_csv(item_stats, "outputs/results/alpha_item_statistics.csv")
readr::write_csv(alpha_drop, "outputs/results/alpha_if_item_dropped.csv")

# ---------------------------------------------------------------------------
# ICCs
# ---------------------------------------------------------------------------
icc_res <- icc_2way(mat_total)
icc_res$label <- dplyr::case_when(
  icc_res$type == "Single_random_raters" ~ "ICC(2,1): two-way random, absolute agreement, single rater",
  icc_res$type == "Average_random_raters" ~ "ICC(2,k): two-way random, absolute agreement, average of 7 raters",
  icc_res$type == "Single_fixed_raters" ~ "ICC(3,1): two-way mixed/consistency, single rater",
  icc_res$type == "Average_fixed_raters" ~ "ICC(3,k): two-way mixed/consistency, average of 7 raters",
  TRUE ~ icc_res$type
)
readr::write_csv(icc_res, "outputs/results/reliability_icc_all.csv")

# ---------------------------------------------------------------------------
# Kendall's W and variance components
# ---------------------------------------------------------------------------
kw <- kendall_w(mat_total)
readr::write_csv(kw, "outputs/results/reliability_kendall_w.csv")

vc <- variance_components(mat_total)
readr::write_csv(vc, "outputs/results/reliability_variance_components.csv")

# ---------------------------------------------------------------------------
# Per-dimension ICCs
# ---------------------------------------------------------------------------
per_dim <- lapply(dims, function(d) {
  w <- analysis_long %>%
    filter(dimension == d) %>%
    select(response_id, rater_id, score) %>%
    tidyr::pivot_wider(id_cols = response_id, names_from = rater_id, values_from = score) %>%
    arrange(response_id)
  m <- as.matrix(w[, -1])
  ic <- icc_2way(m)
  ic$dimension <- d
  ic
}) %>% bind_rows()
readr::write_csv(per_dim, "outputs/results/reliability_per_dimension.csv")

# ---------------------------------------------------------------------------
# Sensitivity: exclude each rater
# ---------------------------------------------------------------------------
sens <- lapply(1:7, function(j) {
  keep <- setdiff(1:7, j)
  m <- mat_total[, keep, drop = FALSE]
  ic <- icc_2way(m)
  kw_j <- kendall_w(m)
  am <- mat_alpha[alpha_mat$rater_id != sprintf("R%02d", j), , drop = FALSE]
  al <- cronbach_alpha(am)
  data.frame(
    excluded = sprintf("R%02d", j),
    n_raters = length(keep),
    alpha = al$alpha, alpha_ci_low = al$ci_low, alpha_ci_high = al$ci_high,
    icc21 = ic$icc[ic$type == "Single_random_raters"],
    icc21_low = ic$ci_low[ic$type == "Single_random_raters"],
    icc21_high = ic$ci_high[ic$type == "Single_random_raters"],
    icc2k = ic$icc[ic$type == "Average_random_raters"],
    icc2k_low = ic$ci_low[ic$type == "Average_random_raters"],
    icc2k_high = ic$ci_high[ic$type == "Average_random_raters"],
    kendall_w = kw_j$W, kendall_p = kw_j$p,
    stringsAsFactors = FALSE
  )
}) %>% bind_rows()

full_row <- data.frame(
  excluded = "None (primary)",
  n_raters = 7,
  alpha = alpha_res$alpha, alpha_ci_low = alpha_res$ci_low, alpha_ci_high = alpha_res$ci_high,
  icc21 = icc_res$icc[icc_res$type == "Single_random_raters"],
  icc21_low = icc_res$ci_low[icc_res$type == "Single_random_raters"],
  icc21_high = icc_res$ci_high[icc_res$type == "Single_random_raters"],
  icc2k = icc_res$icc[icc_res$type == "Average_random_raters"],
  icc2k_low = icc_res$ci_low[icc_res$type == "Average_random_raters"],
  icc2k_high = icc_res$ci_high[icc_res$type == "Average_random_raters"],
  kendall_w = kw$W, kendall_p = kw$p,
  stringsAsFactors = FALSE
)
sens <- bind_rows(full_row, sens)
readr::write_csv(sens, "outputs/results/reliability_sensitivity.csv")

# ---------------------------------------------------------------------------
# Summary table for the manuscript
# ---------------------------------------------------------------------------
icc21 <- icc_res %>% filter(type == "Single_random_raters")
icc2k <- icc_res %>% filter(type == "Average_random_raters")
icc31 <- icc_res %>% filter(type == "Single_fixed_raters")
icc3k <- icc_res %>% filter(type == "Average_fixed_raters")

reliability_summary <- bind_rows(
  data.frame(metric = "Cronbach alpha", value = alpha_res$alpha,
             ci_low = alpha_res$ci_low, ci_high = alpha_res$ci_high,
             note = "112 rater-response vectors x 5 dimensions; Feldt CI",
             stringsAsFactors = FALSE),
  data.frame(metric = "ICC(2,1)", value = icc21$icc, ci_low = icc21$ci_low, ci_high = icc21$ci_high,
             note = "16 responses x 7 raters; total scores; absolute agreement",
             stringsAsFactors = FALSE),
  data.frame(metric = "ICC(2,k)", value = icc2k$icc, ci_low = icc2k$ci_low, ci_high = icc2k$ci_high,
             note = "Average of 7 raters; absolute agreement",
             stringsAsFactors = FALSE),
  data.frame(metric = "ICC(3,1) consistency", value = icc31$icc, ci_low = icc31$ci_low, ci_high = icc31$ci_high,
             note = "Consistency-based single-rater ICC",
             stringsAsFactors = FALSE),
  data.frame(metric = "ICC(3,k) consistency", value = icc3k$icc, ci_low = icc3k$ci_low, ci_high = icc3k$ci_high,
             note = "Consistency-based average-rater ICC",
             stringsAsFactors = FALSE),
  data.frame(metric = "Kendall W", value = kw$W, ci_low = NA_real_, ci_high = NA_real_,
             note = sprintf("chi-square = %.2f, df = %d, p = %s", kw$chi_square, kw$df, fmt_p(kw$p)),
             stringsAsFactors = FALSE)
)
readr::write_csv(reliability_summary, "outputs/results/reliability_summary.csv")

# Manuscript Table 6
table6 <- reliability_summary %>%
  mutate(
    Estimate = ifelse(metric == "Kendall W", sprintf("%.3f", value), sprintf("%.3f", value)),
    `95% CI` = ifelse(is.na(ci_low), "-", sprintf("%.3f to %.3f", ci_low, ci_high)),
    Metric = metric,
    Note = note
  ) %>%
  select(Metric, Estimate, `95% CI`, Note)
readr::write_csv(table6, "outputs/tables/Table6_reliability.csv")

# Variance components table
vc_table <- vc %>%
  mutate(across(c(variance, percent), ~round(.x, 3))) %>%
  select(Component = component, Variance = variance, `Percent of total` = percent)
readr::write_csv(vc_table, "outputs/tables/TableS_reliability_variance_components.csv")

# Key numbers
key <- bind_rows(
  data.frame(quantity = "Cronbach alpha", value = alpha_res$alpha),
  data.frame(quantity = "Alpha CI lower", value = alpha_res$ci_low),
  data.frame(quantity = "Alpha CI upper", value = alpha_res$ci_high),
  data.frame(quantity = "ICC(2,1)", value = icc21$icc),
  data.frame(quantity = "ICC(2,1) CI lower", value = icc21$ci_low),
  data.frame(quantity = "ICC(2,1) CI upper", value = icc21$ci_high),
  data.frame(quantity = "ICC(2,k)", value = icc2k$icc),
  data.frame(quantity = "ICC(2,k) CI lower", value = icc2k$ci_low),
  data.frame(quantity = "ICC(2,k) CI upper", value = icc2k$ci_high),
  data.frame(quantity = "Kendall W", value = kw$W),
  data.frame(quantity = "Kendall W chi-square", value = kw$chi_square),
  data.frame(quantity = "Kendall W p", value = kw$p),
  data.frame(quantity = "Variance response percent", value = vc$percent[vc$component == "Response (target)"]),
  data.frame(quantity = "Variance rater percent", value = vc$percent[vc$component == "Rater (evaluator)"]),
  data.frame(quantity = "Variance residual percent", value = vc$percent[vc$component == "Residual"])
)
readr::write_csv(key, "outputs/results/reliability_key_numbers.csv")

message("Reliability analysis complete: alpha = ", fmt_num(alpha_res$alpha, 3),
        "; ICC(2,1) = ", fmt_num(icc21$icc, 3),
        "; ICC(2,k) = ", fmt_num(icc2k$icc, 3), ".")
