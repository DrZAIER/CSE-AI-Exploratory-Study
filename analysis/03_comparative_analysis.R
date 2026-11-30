# =============================================================================
# 03_comparative_analysis.R
# Primary and secondary paired comparisons, exact Wilcoxon tests, effect
# sizes, confidence intervals, multiplicity diagnostics and mixed models.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(lme4)
  library(lmerTest)
})

source("analysis/R/functions.R")

scores_long <- readr::read_csv("data/processed/analysis_long.csv", show_col_types = FALSE) %>%
  mutate(
    dimension = factor(dimension, levels = c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")),
    condition = factor(condition, levels = c("A", "B")),
    question = factor(question),
    rater = factor(rater)
  )
response_scores <- readr::read_csv("data/processed/response_scores.csv", show_col_types = FALSE) %>%
  mutate(condition = factor(condition, levels = c("A", "B")),
         question = factor(question), rater = factor(rater))

# ---------------------------------------------------------------------------
# Helper: wide paired matrix by question or rater
# ---------------------------------------------------------------------------
make_pairs <- function(data, id_col, value_col = "value") {
  data %>%
    select(all_of(c(id_col, "condition", value_col))) %>%
    tidyr::pivot_wider(id_cols = all_of(id_col), names_from = condition,
                       values_from = all_of(value_col)) %>%
    arrange(.data[[id_col]])
}

# ---------------------------------------------------------------------------
# 1. PRIMARY: question-level paired analysis (n = 8 question means)
# ---------------------------------------------------------------------------
q_overall <- response_scores %>%
  group_by(question, condition) %>%
  summarise(value = mean(total), .groups = "drop") %>%
  make_pairs("question")

primary_overall <- paired_summary(q_overall$A, q_overall$B,
                                  label = "Overall QAMAI (question-level, n=8)",
                                  B = 10000, seed = 20261126) %>%
  mutate(analysis = "Primary: question-level", scale = "Total (5-25)")

# Dimension-level question means
q_dim <- scores_long %>%
  group_by(question, condition, dimension) %>%
  summarise(value = mean(score), .groups = "drop")

primary_dimensions <- q_dim %>%
  group_by(dimension) %>%
  group_modify(~{
    w <- make_pairs(.x, "question")
    paired_summary(w$A, w$B, label = as.character(.y$dimension),
                   B = 10000, seed = 20261126)
  }) %>%
  ungroup() %>%
  mutate(analysis = "Primary: question-level", scale = "Dimension (1-5)")

primary_table <- bind_rows(
  primary_overall %>% mutate(dimension = "Overall"),
  primary_dimensions
) %>%
  select(analysis, scale, dimension, everything())

readr::write_csv(primary_table, "outputs/results/primary_question_level_analysis.csv")

# ---------------------------------------------------------------------------
# 2. SECONDARY: evaluator-level paired analysis (n = 7 evaluator means)
# ---------------------------------------------------------------------------
e_overall <- response_scores %>%
  group_by(rater, condition) %>%
  summarise(value = mean(total), .groups = "drop") %>%
  make_pairs("rater")

secondary_overall <- paired_summary(e_overall$A, e_overall$B,
                                    label = "Overall QAMAI (evaluator-level, n=7)",
                                    B = 10000, seed = 20261126) %>%
  mutate(analysis = "Secondary: evaluator-level", scale = "Total (5-25)")

e_dim <- scores_long %>%
  group_by(rater, condition, dimension) %>%
  summarise(value = mean(score), .groups = "drop")

secondary_dimensions <- e_dim %>%
  group_by(dimension) %>%
  group_modify(~{
    w <- make_pairs(.x, "rater")
    paired_summary(w$A, w$B, label = as.character(.y$dimension),
                   B = 10000, seed = 20261126)
  }) %>%
  ungroup() %>%
  mutate(analysis = "Secondary: evaluator-level", scale = "Dimension (1-5)")

secondary_table <- bind_rows(
  secondary_overall %>% mutate(dimension = "Overall"),
  secondary_dimensions
) %>%
  select(analysis, scale, dimension, everything())

readr::write_csv(secondary_table, "outputs/results/secondary_evaluator_level_analysis.csv")

# ---------------------------------------------------------------------------
# 3. THEMATIC COMPARISONS (8 questions; 7 paired raters per question)
# ---------------------------------------------------------------------------
theme_rows <- list()
for (q in levels(response_scores$question)) {
  w <- response_scores %>%
    filter(question == q) %>%
    select(rater, condition, total) %>%
    tidyr::pivot_wider(id_cols = rater, names_from = condition, values_from = total) %>%
    arrange(rater)
  s <- paired_summary(w$A, w$B, label = q, B = 10000, seed = 20261126)
  meta <- response_scores %>% filter(question == q) %>% slice(1) %>%
    select(question, question_id, domain, core_topic)
  theme_rows[[q]] <- bind_cols(meta, s)
}
thematic <- bind_rows(theme_rows) %>%
  mutate(
    bonferroni_p = pmin(1, p_exact * 8),
    min_attainable_p = 2 / 2^n_nonzero,
    bonferroni_threshold = .05 / 8,
    threshold_attainable = min_attainable_p <= bonferroni_threshold,
    exploratory_note = "Exploratory; no Bonferroni-adjusted significance is attainable with 7 non-zero pairs."
  )

readr::write_csv(thematic, "outputs/results/thematic_comparisons.csv")

# ---------------------------------------------------------------------------
# 4. EXACT SIGN-FLIP TEST FOR THE MEAN DIFFERENCE (sensitivity)
# ---------------------------------------------------------------------------
signflip_mean <- function(x, y) {
  d <- as.numeric(y) - as.numeric(x)
  n <- length(d)
  obs <- mean(d)
  signs <- as.matrix(expand.grid(rep(list(c(1, -1)), n)))
  perm <- as.vector(signs %*% d) / n
  p <- mean(abs(perm) >= abs(obs) - 1e-12)
  data.frame(n = n, observed_mean_diff = obs, p_signflip = p)
}

signflip_results <- bind_rows(
  signflip_mean(q_overall$A, q_overall$B) %>% mutate(analysis = "Question-level (n=8)"),
  signflip_mean(e_overall$A, e_overall$B) %>% mutate(analysis = "Evaluator-level (n=7)")
)
readr::write_csv(signflip_results, "outputs/results/signflip_mean_tests.csv")

# ---------------------------------------------------------------------------
# 5. MIXED-EFFECTS MODELS (sensitivity / variance decomposition)
# ---------------------------------------------------------------------------
resp <- response_scores %>%
  mutate(condition = factor(condition, levels = c("A", "B")),
         question = factor(question), rater = factor(rater))

long <- scores_long %>%
  mutate(condition = factor(condition, levels = c("A", "B")),
         question = factor(question), rater = factor(rater))

extract_lmer <- function(model, model_name, term = "conditionB") {
  if (inherits(model, "try-error") || is.null(model)) {
    return(data.frame(model = model_name, term = term, estimate = NA_real_,
                      se = NA_real_, df = NA_real_, t = NA_real_, p = NA_real_,
                      ci_low = NA_real_, ci_high = NA_real_, nobs = NA_integer_,
                      singular = NA, converged = FALSE, note = "Model failed to fit",
                      stringsAsFactors = FALSE))
  }
  co <- summary(model)$coefficients
  if (!term %in% rownames(co)) {
    return(data.frame(model = model_name, term = term, estimate = NA_real_,
                      se = NA_real_, df = NA_real_, t = NA_real_, p = NA_real_,
                      ci_low = NA_real_, ci_high = NA_real_, nobs = nobs(model),
                      singular = lme4::isSingular(model), converged = TRUE,
                      note = "Term not estimable", stringsAsFactors = FALSE))
  }
  ci <- tryCatch(stats::confint(model, parm = term, method = "Wald"),
                 error = function(e) matrix(c(NA, NA), nrow = 1))
  conv <- length(model@optinfo$conv$lme4$messages) == 0
  data.frame(
    model = model_name, term = term,
    estimate = co[term, "Estimate"], se = co[term, "Std. Error"],
    df = co[term, "df"], t = co[term, "t value"], p = co[term, "Pr(>|t|)"],
    ci_low = ci[1, 1], ci_high = ci[1, 2], nobs = nobs(model),
    singular = lme4::isSingular(model), converged = conv,
    note = ifelse(conv, "", paste(model@optinfo$conv$lme4$messages, collapse = "; ")),
    stringsAsFactors = FALSE
  )
}

m1 <- tryCatch(lmerTest::lmer(total ~ condition + (1 | question) + (1 | rater),
                              data = resp, REML = TRUE), error = function(e) e)
m2 <- tryCatch(lmerTest::lmer(total ~ condition + (1 + condition | question) + (1 | rater),
                              data = resp, REML = TRUE), error = function(e) e)
m3 <- tryCatch(lmerTest::lmer(total ~ condition + (1 | question) + (1 + condition | rater),
                              data = resp, REML = TRUE), error = function(e) e)
m4 <- tryCatch(lmerTest::lmer(score ~ condition + dimension + (1 | question) + (1 | rater),
                              data = long, REML = TRUE), error = function(e) e)
m5 <- tryCatch(lmerTest::lmer(score ~ condition * dimension + (1 | question) + (1 | rater),
                              data = long, REML = TRUE), error = function(e) e)

mixed_models <- bind_rows(
  extract_lmer(m1, "M1: total ~ condition + (1|question) + (1|rater)"),
  extract_lmer(m2, "M2: total ~ condition + (1+condition|question) + (1|rater)"),
  extract_lmer(m3, "M3: total ~ condition + (1|question) + (1+condition|rater)"),
  extract_lmer(m4, "M4: score ~ condition + dimension + (1|question) + (1|rater)"),
  extract_lmer(m5, "M5: score ~ condition*dimension + (1|question) + (1|rater)")
)
readr::write_csv(mixed_models, "outputs/results/mixed_models.csv")

# Fixed-effect tables for the interaction model (all terms)
m5_terms <- if (!inherits(m5, "try-error")) {
  co <- summary(m5)$coefficients
  data.frame(term = rownames(co), estimate = co[, "Estimate"], se = co[, "Std. Error"],
             df = co[, "df"], t = co[, "t value"], p = co[, "Pr(>|t|)"],
             stringsAsFactors = FALSE)
} else data.frame()
readr::write_csv(m5_terms, "outputs/results/mixed_model_M5_terms.csv")

# ---------------------------------------------------------------------------
# 6. MULTIPLICITY DIAGNOSTICS
# ---------------------------------------------------------------------------
multiplicity <- data.frame(
  family = c("Overall + 5 dimensions (secondary)", "Eight CSE themes"),
  n_tests = c(6, 8),
  bonferroni_threshold = c(.05 / 6, .05 / 8),
  n_pairs = c(8, 7),
  min_attainable_two_sided_exact_p = c(2 / 2^8, 2 / 2^7),
  attainable = c((2 / 2^8) <= (.05 / 6), (2 / 2^7) <= (.05 / 8)),
  note = c(
    "Overall is the single primary test; dimensions are secondary and descriptive.",
    "With 7 non-zero pairs, the smallest exact two-sided p is .015625, above .00625; adjusted significance is unattainable."
  )
)
readr::write_csv(multiplicity, "outputs/results/multiplicity_diagnostics.csv")

message("Comparative analysis complete: primary exact p = ",
        fmt_p(primary_overall$p_exact), "; evaluator-level exact p = ",
        fmt_p(secondary_overall$p_exact), ".")
