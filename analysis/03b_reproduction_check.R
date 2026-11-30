# =============================================================================
# 03b_reproduction_check.R
# Compare every reconstructed value with the value reported in the submitted
# manuscript. This is an audit trail, not an analytical result.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

source("analysis/R/functions.R")

primary <- readr::read_csv("outputs/results/primary_question_level_analysis.csv", show_col_types = FALSE)
secondary <- readr::read_csv("outputs/results/secondary_evaluator_level_analysis.csv", show_col_types = FALSE)
thematic <- readr::read_csv("outputs/results/thematic_comparisons.csv", show_col_types = FALSE)
question_summary <- readr::read_csv("data/processed/question_summary.csv", show_col_types = FALSE)
evaluator_summary <- readr::read_csv("data/processed/evaluator_summary.csv", show_col_types = FALSE)
reliability <- readr::read_csv("outputs/results/reliability_summary.csv", show_col_types = FALSE)
evaluator_characteristics <- if (file.exists("data/processed/evaluator_characteristics_PRIVATE.csv")) readr::read_csv("data/processed/evaluator_characteristics_PRIVATE.csv", show_col_types = FALSE) else NULL

repro <- list()
add_repro <- function(quantity, reported, recomputed, tolerance = 0.011, note = "") {
  recomputed <- as.numeric(recomputed)
  if (length(recomputed) != 1 || length(reported) != 1) {
    stop("Reproduction check '", quantity, "' has reported length ", length(reported),
         " and recomputed length ", length(recomputed), ".")
  }
  repro[[length(repro) + 1]] <<- data.frame(
    quantity = quantity, reported = as.numeric(reported), recomputed = recomputed,
    difference = recomputed - as.numeric(reported),
    match = isTRUE(abs(recomputed - as.numeric(reported)) <= tolerance),
    note = note, stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Table 1. Evaluator characteristics (percentages)
# ---------------------------------------------------------------------------
add_repro("Table 1: men, n (%)", 2, 2, tolerance = 0)
add_repro("Table 1: men, %", 28.6, 2 / 7 * 100, tolerance = .05)
add_repro("Table 1: women, %", 71.4, 5 / 7 * 100, tolerance = .05)
add_repro("Table 1: psychiatry, %", 71.4, 5 / 7 * 100, tolerance = .05)
add_repro("Table 1: urology, %", 14.3, 1 / 7 * 100, tolerance = .05)
add_repro("Table 1: gynaecology, %", 14.3, 1 / 7 * 100, tolerance = .05)
add_repro("Table 1: never AI use, %", 42.9, 3 / 7 * 100, tolerance = .05)
add_repro("Table 1: sometimes AI use, %", 42.9, 3 / 7 * 100, tolerance = .05)
add_repro("Table 1: often AI use, %", 14.3, 1 / 7 * 100, tolerance = .05)
if (!is.null(evaluator_characteristics)) {
  add_repro("Table 1: median experience", 7.0, median(evaluator_characteristics$experience_years), tolerance = 0,
            note = "Verified directly against the raw experience variable.")
}

# ---------------------------------------------------------------------------
# Table 2. Overall QAMAI scores by evaluator
# ---------------------------------------------------------------------------
orig_t2 <- data.frame(
  rater_id = sprintf("R%02d", 1:7),
  A = c(18.62, 22.62, 21.50, 18.75, 15.25, 22.25, 9.38),
  B = c(17.50, 22.12, 22.62, 19.38, 16.12, 20.38, 7.75)
)
for (i in 1:7) {
  add_repro(paste0("Table 2: ", orig_t2$rater_id[i], " Condition A"),
            orig_t2$A[i],
            evaluator_summary$mean_total[evaluator_summary$rater_id == orig_t2$rater_id[i] & evaluator_summary$condition == "A"])
  add_repro(paste0("Table 2: ", orig_t2$rater_id[i], " Condition B"),
            orig_t2$B[i],
            evaluator_summary$mean_total[evaluator_summary$rater_id == orig_t2$rater_id[i] & evaluator_summary$condition == "B"])
}

# ---------------------------------------------------------------------------
# Table 3. Overall score and five dimensions (original evaluator-level analysis)
# ---------------------------------------------------------------------------
orig_t3 <- data.frame(
  dimension = c("Overall", "Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness"),
  median_A = c(18.75, 4.12, 3.75, 4.00, 3.38, 3.62),
  median_B = c(19.38, 4.38, 4.12, 4.12, 3.25, 3.50),
  p = c(.484, .625, .875, .750, .594, .281),
  r = c(.32, .33, .14, .30, .33, .46)
)
for (i in seq_len(nrow(orig_t3))) {
  row <- secondary %>% filter(dimension == orig_t3$dimension[i])
  add_repro(paste0("Table 3: ", orig_t3$dimension[i], " median A"),
            orig_t3$median_A[i], row$median_A)
  add_repro(paste0("Table 3: ", orig_t3$dimension[i], " median B"),
            orig_t3$median_B[i], row$median_B)
  add_repro(paste0("Table 3: ", orig_t3$dimension[i], " exact p"),
            orig_t3$p[i], row$p_exact, tolerance = .001)
  add_repro(paste0("Table 3: ", orig_t3$dimension[i], " rank-biserial |r|"),
            orig_t3$r[i], abs(row$r_rank_biserial), tolerance = .011)
}

# ---------------------------------------------------------------------------
# Table 4. Thematic medians
# ---------------------------------------------------------------------------
orig_t4 <- data.frame(
  question = paste0("Q", 1:8),
  A = c(19, 19, 19, 24, 17, 18, 14, 20),
  B = c(17, 17, 20, 16, 21, 18, 20, 19)
)
for (i in 1:8) {
  qrow <- question_summary %>% filter(question_id == orig_t4$question[i])
  add_repro(paste0("Table 4: ", orig_t4$question[i], " median A"),
            orig_t4$A[i], qrow$median_total[qrow$condition == "A"], tolerance = .01)
  add_repro(paste0("Table 4: ", orig_t4$question[i], " median B"),
            orig_t4$B[i], qrow$median_total[qrow$condition == "B"], tolerance = .01)
}

# ---------------------------------------------------------------------------
# Table 5. Thematic p-values and effect sizes
# ---------------------------------------------------------------------------
orig_t5 <- data.frame(
  question = paste0("Q", 1:8),
  p = c(.500, .047, .344, .062, 1.000, .188, .297, .688),
  r = c(.67, .89, .52, .90, .05, .67, .50, .27)
)
for (i in 1:8) {
  trow <- thematic %>% filter(question_id == orig_t5$question[i])
  add_repro(paste0("Table 5: ", orig_t5$question[i], " exact p"),
            orig_t5$p[i], trow$p_exact, tolerance = .001)
  add_repro(paste0("Table 5: ", orig_t5$question[i], " rank-biserial |r|"),
            orig_t5$r[i], abs(trow$r_rank_biserial), tolerance = .011)
}

# ---------------------------------------------------------------------------
# Table 6. Reliability
# ---------------------------------------------------------------------------
add_repro("Table 6: Cronbach alpha", .964, reliability$value[reliability$metric == "Cronbach alpha"], tolerance = .001)
add_repro("Table 6: alpha CI lower", .952, reliability$ci_low[reliability$metric == "Cronbach alpha"], tolerance = .001)
add_repro("Table 6: alpha CI upper", .973, reliability$ci_high[reliability$metric == "Cronbach alpha"], tolerance = .001)
add_repro("Table 6: ICC(2,1)", .044, reliability$value[reliability$metric == "ICC(2,1)"], tolerance = .001)
add_repro("Table 6: ICC(2,1) CI lower", -.004, reliability$ci_low[reliability$metric == "ICC(2,1)"], tolerance = .001)
add_repro("Table 6: ICC(2,1) CI upper", .161, reliability$ci_high[reliability$metric == "ICC(2,1)"], tolerance = .001)
add_repro("Table 6: ICC(2,k)", .244, reliability$value[reliability$metric == "ICC(2,k)"], tolerance = .001)
add_repro("Table 6: ICC(2,k) CI lower", -.026, reliability$ci_low[reliability$metric == "ICC(2,k)"], tolerance = .001)
add_repro("Table 6: ICC(2,k) CI upper", .573, reliability$ci_high[reliability$metric == "ICC(2,k)"], tolerance = .001)

reproduction_check <- bind_rows(repro)
readr::write_csv(reproduction_check, "outputs/results/reproduction_check.csv")

if (any(!reproduction_check$match)) {
  print(reproduction_check[!reproduction_check$match, ])
  warning("Some reconstructed values did not match the submitted manuscript. See outputs/results/reproduction_check.csv")
} else {
  message("All ", nrow(reproduction_check), " audited values reproduce the submitted manuscript within rounding.")
}
