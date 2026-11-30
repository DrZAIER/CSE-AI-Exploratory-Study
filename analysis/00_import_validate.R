# =============================================================================
# 00_import_validate.R
# Import the original SPSS file without modifying it, validate the expected
# 7 raters x 8 questions x 2 conditions x 5 dimensions structure, and build
# tidy analysis datasets.
# =============================================================================

suppressPackageStartupMessages({
  library(haven)
  library(dplyr)
  library(tidyr)
  library(stringr)
})

source("analysis/R/functions.R")

raw_path <- file.path("data", "raw", "Sans titre3.sav")
if (!file.exists(raw_path)) {
  stop("Mandatory file not found: ", raw_path,
       "\nRun this script from the project root (the folder containing run_all.R).")
}

raw <- haven::read_sav(raw_path)

# ---------------------------------------------------------------------------
# Structural validation
# ---------------------------------------------------------------------------
checks <- list()
add_check <- function(name, expected, observed, pass, note = "") {
  checks[[length(checks) + 1]] <<- data.frame(
    check = name, expected = as.character(expected), observed = as.character(observed),
    pass = as.logical(pass), note = note, stringsAsFactors = FALSE
  )
}

add_check("Raw dataset rows (evaluators)", 7, nrow(raw), nrow(raw) == 7)
add_check("Raw dataset columns", 95, ncol(raw), ncol(raw) == 95)

expected_score_starts <- c(8, 19, 30, 41, 52, 63, 74, 85)
expected_separators <- c(7, 18, 29, 40, 51, 62, 73, 84)
score_cols <- unlist(lapply(expected_score_starts, function(s) s:(s + 9)))
score_cols <- score_cols[score_cols <= ncol(raw)]

add_check("Score columns detected", 80, length(score_cols), length(score_cols) == 80)
add_check("Separator columns are empty",
          "all empty",
          paste(sum(!vapply(raw[expected_separators], function(x) all(is.na(x)), logical(1))), "non-empty"),
          all(vapply(raw[expected_separators], function(x) all(is.na(x)), logical(1))),
          "Columns named Domaine1...Domaine8 are layout separators.")

# Validate each block: 10 score columns, 5 A + 5 B
block_info <- lapply(seq_along(expected_score_starts), function(q) {
  s <- expected_score_starts[q]
  nm <- names(raw)[s:(s + 9)]
  a <- nm[grepl("_A_", nm)]
  b <- nm[grepl("_B_", nm)]
  list(q = q, names = nm, n_a = length(a), n_b = length(b), a = a, b = b)
})

add_check("Each question block has 5 Condition A columns",
          "5 per block",
          paste(vapply(block_info, `[[`, integer(1), "n_a"), collapse = ","),
          all(vapply(block_info, `[[`, integer(1), "n_a") == 5))
add_check("Each question block has 5 Condition B columns",
          "5 per block",
          paste(vapply(block_info, `[[`, integer(1), "n_b"), collapse = ","),
          all(vapply(block_info, `[[`, integer(1), "n_b") == 5))

# ---------------------------------------------------------------------------
# Build long scores
# ---------------------------------------------------------------------------
dimensions <- c("Accuracy", "Clarity", "Relevance", "Completeness", "Usefulness")
domains <- c(
  "Violence and safety",
  "Skills for health and well-being",
  "Relationships",
  "Values, rights, and culture",
  "Gender",
  "Body and human development",
  "Sexuality and sexual behaviour",
  "Sexual and reproductive health"
)
core_topics <- c(
  "Consent and boundaries",
  "Emotional management",
  "Friendships",
  "Social norms and bullying",
  "Gender roles and stereotypes",
  "Body image and puberty",
  "Masturbation",
  "Contraception and STIs"
)
age_tiers <- c("10-12 years", "10-12 years", "12-15 years", "12-15 years",
               "12-15 years", "12-15 years", "15-19 years", "15-19 years")

long_list <- vector("list", 7 * 8 * 2 * 5)
idx <- 0L
for (r in seq_len(nrow(raw))) {
  for (q in seq_along(expected_score_starts)) {
    s <- expected_score_starts[q]
    nm <- names(raw)[s:(s + 9)]
    for (cond in c("A", "B")) {
      cond_cols <- nm[grepl(paste0("_", cond, "_"), nm)]
      if (length(cond_cols) != 5) stop("Question ", q, " condition ", cond, " does not have 5 dimension columns.")
      for (j in seq_along(cond_cols)) {
        idx <- idx + 1L
        long_list[[idx]] <- data.frame(
          rater = r,
          question = q,
          condition = cond,
          dimension = dimensions[j],
          score = as.numeric(raw[[cond_cols[j]]][r]),
          stringsAsFactors = FALSE
        )
      }
    }
  }
}
scores_long <- bind_rows(long_list)

scores_long <- scores_long %>%
  mutate(
    rater_id = sprintf("R%02d", rater),
    question_id = sprintf("Q%d", question),
    response_id = paste0(question_id, "_", condition),
    domain = domains[question],
    core_topic = core_topics[question],
    age_tier = age_tiers[question],
    condition_label = ifelse(condition == "A", "Question-only", "Role-and-constraint"),
    dimension = factor(dimension, levels = dimensions),
    condition = factor(condition, levels = c("A", "B"))
  ) %>%
  select(rater, rater_id, question, question_id, domain, core_topic, age_tier,
         condition, condition_label, response_id, dimension, score)

# ---------------------------------------------------------------------------
# Critical data checks
# ---------------------------------------------------------------------------
add_check("Long dataset rows", 560, nrow(scores_long), nrow(scores_long) == 560)
add_check("Missing scores", 0, sum(is.na(scores_long$score)), sum(is.na(scores_long$score)) == 0)
add_check("Score range 1-5", "1 to 5",
          paste(range(scores_long$score), collapse = " to "),
          all(scores_long$score >= 1 & scores_long$score <= 5))
add_check("Scores are integers", "all integers",
          paste(sum(scores_long$score != round(scores_long$score)), "non-integers"),
          all(scores_long$score == round(scores_long$score)))
add_check("Unique raters", 7, n_distinct(scores_long$rater), n_distinct(scores_long$rater) == 7)
add_check("Unique questions", 8, n_distinct(scores_long$question), n_distinct(scores_long$question) == 8)
add_check("Unique conditions", 2, n_distinct(scores_long$condition), n_distinct(scores_long$condition) == 2)
add_check("Unique dimensions", 5, n_distinct(scores_long$dimension), n_distinct(scores_long$dimension) == 5)
add_check("Unique response IDs", 16, n_distinct(scores_long$response_id), n_distinct(scores_long$response_id) == 16)
add_check("Duplicate rater-question-condition-dimension rows", 0,
          sum(duplicated(scores_long[, c("rater", "question", "condition", "dimension")])),
          sum(duplicated(scores_long[, c("rater", "question", "condition", "dimension")])) == 0)

cell_counts <- scores_long %>%
  count(rater, question, condition) %>%
  pull(n)
add_check("Each rater-question-condition cell has 5 dimensions", "5 for all 112 cells",
          paste(range(cell_counts), collapse = " to "), all(cell_counts == 5))

response_counts <- scores_long %>%
  count(response_id) %>%
  pull(n)
add_check("Each response has 7 raters x 5 dimensions", 35,
          paste(range(response_counts), collapse = " to "), all(response_counts == 35))

rater_counts <- scores_long %>%
  count(rater_id) %>%
  pull(n)
add_check("Each rater scored all 16 responses x 5 dimensions", 80,
          paste(range(rater_counts), collapse = " to "), all(rater_counts == 80))

# ---------------------------------------------------------------------------
# Demographics (kept local; not for public release)
# ---------------------------------------------------------------------------
specialty_raw <- as.character(raw[[1]])
sex_raw <- as.character(raw[[2]])
experience <- as.numeric(raw[[3]])
educator_raw <- as.character(raw[[4]])
adolescent_raw <- as.character(raw[[5]])
ai_raw <- as.character(raw[[6]])
blinding_raw <- as.character(raw[[95]])

recode_specialty <- function(x) {
  x <- trimws(x)
  dplyr::case_when(
    grepl("Psychiatre", x, ignore.case = TRUE) ~ "Psychiatry",
    grepl("Psychiatrie", x, ignore.case = TRUE) ~ "Psychiatry",
    grepl("Urolog", x, ignore.case = TRUE) ~ "Urology",
    grepl("Gyn", x, ignore.case = TRUE) ~ "Gynaecology",
    TRUE ~ x
  )
}
recode_sex <- function(x) {
  x <- trimws(x)
  dplyr::case_when(
    grepl("F", x, ignore.case = TRUE) ~ "Women",
    grepl("M", x, ignore.case = TRUE) ~ "Men",
    TRUE ~ x
  )
}
recode_yesno <- function(x) ifelse(grepl("^Oui", trimws(x), ignore.case = TRUE), "Yes", "No")
recode_ai <- function(x) {
  x <- trimws(x)
  dplyr::case_when(
    grepl("Jamais", x, ignore.case = TRUE) ~ "Never",
    grepl("Parfois", x, ignore.case = TRUE) ~ "Sometimes",
    grepl("Souvent", x, ignore.case = TRUE) ~ "Often",
    TRUE ~ x
  )
}
recode_blinding <- function(x) {
  x <- trimws(x)
  dplyr::case_when(
    grepl("R.*ponse 1", x) ~ "Response 1 seemed better",
    grepl("R.*ponse 2", x) ~ "Response 2 seemed better",
    grepl("Incertain", x, ignore.case = TRUE) ~ "Uncertain",
    TRUE ~ x
  )
}

evaluator_characteristics <- data.frame(
  rater = seq_len(nrow(raw)),
  rater_id = sprintf("R%02d", seq_len(nrow(raw))),
  specialty = recode_specialty(specialty_raw),
  sex = recode_sex(sex_raw),
  experience_years = experience,
  educator = recode_yesno(educator_raw),
  adolescent_practice = recode_yesno(adolescent_raw),
  ai_use = recode_ai(ai_raw),
  blinding_impression = recode_blinding(blinding_raw),
  stringsAsFactors = FALSE
)

add_check("Demographic rows complete", 7, sum(stats::complete.cases(evaluator_characteristics)),
          sum(stats::complete.cases(evaluator_characteristics)) == 7)

# ---------------------------------------------------------------------------
# Response-level and question-level summaries
# ---------------------------------------------------------------------------
response_scores <- scores_long %>%
  group_by(rater, rater_id, question, question_id, domain, core_topic, age_tier,
           condition, condition_label, response_id) %>%
  summarise(total = sum(score), .groups = "drop") %>%
  mutate(
    total_pct = (total - 5) / 20 * 100,
    quality_band = quality_band(total_pct)
  )

dimension_wide <- scores_long %>%
  select(rater, rater_id, question, question_id, condition, response_id, dimension, score) %>%
  pivot_wider(names_from = dimension, values_from = score) %>%
  mutate(total = Accuracy + Clarity + Relevance + Completeness + Usefulness,
         total_pct = (total - 5) / 20 * 100)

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

dimension_summary_evaluator <- scores_long %>%
  group_by(rater, rater_id, condition, condition_label, dimension) %>%
  summarise(mean_score = mean(score), sd_score = sd(score),
            median_score = median(score),
            q1 = quantile(score, .25), q3 = quantile(score, .75),
            .groups = "drop")

dimension_summary_question <- scores_long %>%
  group_by(question, question_id, domain, condition, condition_label, dimension) %>%
  summarise(mean_score = mean(score), sd_score = sd(score),
            median_score = median(score),
            q1 = quantile(score, .25), q3 = quantile(score, .75),
            .groups = "drop")

# ---------------------------------------------------------------------------
# Save processed data
# ---------------------------------------------------------------------------
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
utils::write.csv(scores_long, "data/processed/scores_long.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(dimension_wide, "data/processed/scores_wide.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(evaluator_characteristics, "data/processed/evaluator_characteristics_PRIVATE.csv",
                 row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(response_scores, "data/processed/response_scores.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(question_summary, "data/processed/question_summary.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(evaluator_summary, "data/processed/evaluator_summary.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(dimension_summary_evaluator, "data/processed/dimension_summary_evaluator.csv",
                 row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(dimension_summary_question, "data/processed/dimension_summary_question.csv",
                 row.names = FALSE, fileEncoding = "UTF-8")

# ---------------------------------------------------------------------------
# Data dictionary
# ---------------------------------------------------------------------------
var_labels <- vapply(raw, function(x) {
  lab <- attr(x, "label")
  if (is.null(lab)) NA_character_ else as.character(lab)
}, character(1))

raw_dict <- data.frame(
  variable = names(raw),
  label = var_labels,
  type = vapply(raw, function(x) class(x)[1], character(1)),
  role = "Raw SPSS variable",
  public_release = "No",
  stringsAsFactors = FALSE
)
raw_dict$role <- "Raw SPSS variable"
raw_dict$role[1:6] <- "Evaluator characteristic (local only; not for public release)"
raw_dict$role[expected_separators] <- "Layout separator (no data)"
raw_dict$role[score_cols] <- "QAMAI item score (1-5)"
raw_dict$role[95] <- "Evaluator blinding/impression item (local only)"
raw_dict$public_release <- "No"
raw_dict$public_release[score_cols] <- "Yes, after de-identification and reshaping"

processed_dict <- data.frame(
  variable = c("rater", "rater_id", "question", "question_id", "domain", "core_topic",
               "age_tier", "condition", "condition_label", "response_id", "dimension",
               "score", "total", "total_pct", "quality_band"),
  description = c(
    "Internal numeric evaluator identifier (1-7)",
    "Anonymised evaluator code (R01-R07)",
    "Question number (1-8)",
    "Question code (Q1-Q8)",
    "UNESCO CSE domain",
    "Core topic within the domain",
    "Age tier as specified in the original protocol",
    "Prompting condition (A = question-only; B = role-and-constraint)",
    "Descriptive prompting-condition label",
    "Unique generated response code (question x condition)",
    "QAMAI dimension",
    "QAMAI item score (1-5)",
    "Total QAMAI score (sum of five items; 5-25)",
    "Normalised total score: ((total - 5) / 20) x 100",
    "Author-defined descriptive quality band"
  ),
  type = c("integer", "character", "integer", "character", "character", "character",
           "character", "character", "character", "character", "character",
           "integer", "integer", "numeric", "character"),
  allowed_values = c("1-7", "R01-R07", "1-8", "Q1-Q8", "8 UNESCO domains",
                     "8 core topics", "10-12, 12-15, 15-19 years", "A, B",
                     "Question-only, Role-and-constraint", "Q1_A ... Q8_B",
                     "Accuracy, Clarity, Relevance, Completeness, Usefulness",
                     "1-5", "5-25", "0-100", "Poor, Average, Good, Very good, Excellent"),
  missing = c(rep("0", 12), "0", "0", "0"),
  public_release = c("No (internal key)", "Yes", "Yes", "Yes", "Yes", "Yes", "Yes",
                     "Yes", "Yes", "Yes", "Yes", "Yes", "Yes", "Yes", "Yes"),
  stringsAsFactors = FALSE
)

data_dictionary <- bind_rows(
  data.frame(section = "Raw SPSS file", variable = raw_dict$variable, label = raw_dict$label,
             description = raw_dict$role, type = raw_dict$type,
             allowed_values = "", missing = "", public_release = raw_dict$public_release,
             stringsAsFactors = FALSE),
  data.frame(section = "Processed analysis dataset", variable = processed_dict$variable,
             label = processed_dict$description, description = processed_dict$description,
             type = processed_dict$type, allowed_values = processed_dict$allowed_values,
             missing = processed_dict$missing, public_release = processed_dict$public_release,
             stringsAsFactors = FALSE)
)
utils::write.csv(data_dictionary, "data/data_dictionary.csv", row.names = FALSE, fileEncoding = "UTF-8")
utils::write.csv(data_dictionary, "data_dictionary.csv", row.names = FALSE, fileEncoding = "UTF-8")

# ---------------------------------------------------------------------------
# Data quality report
# ---------------------------------------------------------------------------
quality_report <- bind_rows(checks)
utils::write.csv(quality_report, "outputs/results/data_quality_report.csv", row.names = FALSE, fileEncoding = "UTF-8")

if (any(!quality_report$pass)) {
  print(quality_report[!quality_report$pass, ])
  stop("One or more critical data-quality checks failed. See outputs/results/data_quality_report.csv")
}

# ---------------------------------------------------------------------------
# Session information
# ---------------------------------------------------------------------------
writeLines(capture.output(sessionInfo()), "outputs/results/session_info.txt")

message("Import and validation complete: ", nrow(scores_long), " dimension-level ratings; ",
        n_distinct(scores_long$response_id), " generated responses; ",
        n_distinct(scores_long$rater_id), " evaluators.")
