# =============================================================================
# functions.R
# Shared analytical functions for the CSE ChatGPT Arabic expert evaluation
# reanalysis. All functions are deterministic except bootstrap helpers, which
# set an explicit seed.
# =============================================================================

# ---------------------------------------------------------------------------
# Exact paired Wilcoxon signed-rank test with midranks and explicit handling
# of zero differences. Enumerates all 2^n sign assignments, so the p-value is
# exact conditional on the observed absolute differences (including ties).
# This reproduces the p-values reported in the original manuscript.
# ---------------------------------------------------------------------------
exact_wilcox_paired <- function(x, y, max_n = 15) {
  stopifnot(length(x) == length(y))
  d <- as.numeric(y) - as.numeric(x)
  d <- d[!is.na(d) & d != 0]
  n <- length(d)
  if (n == 0) {
    return(list(p = 1, W = 0, n = 0, r = 0, ranks = numeric(0), method = "no non-zero pairs"))
  }
  if (n > max_n) {
    wt <- stats::wilcox.test(y, x, paired = TRUE, exact = FALSE, correct = TRUE)
    r <- rank_biserial(x, y)
    return(list(p = wt$p.value, W = unname(wt$statistic), n = n, r = r,
                ranks = NULL, method = "normal approximation (n > max_n)"))
  }
  rk <- rank(abs(d), ties.method = "average")
  obs <- sum(rk[d > 0])
  signs <- as.matrix(expand.grid(rep(list(c(1, -1)), n)))
  # W+ for every sign assignment
  wp <- as.vector((signs > 0) %*% rk)
  p_low <- mean(wp <= obs)
  p_high <- mean(wp >= obs)
  p <- min(1, 2 * min(p_low, p_high))
  r <- (2 * obs - sum(rk)) / sum(rk)
  list(p = p, W = obs, n = n, r = r, ranks = rk,
       method = "exact sign-flip distribution with midranks")
}

# ---------------------------------------------------------------------------
# Paired rank-biserial correlation (sign: Condition B - Condition A)
# ---------------------------------------------------------------------------
rank_biserial <- function(x, y) {
  d <- as.numeric(y) - as.numeric(x)
  d <- d[!is.na(d) & d != 0]
  if (length(d) == 0) return(0)
  rk <- rank(abs(d), ties.method = "average")
  wp <- sum(rk[d > 0]); wn <- sum(rk[d < 0])
  (wp - wn) / (wp + wn)
}

# ---------------------------------------------------------------------------
# Hodges-Lehmann estimate for paired differences
# ---------------------------------------------------------------------------
hodges_lehmann <- function(x, y) {
  d <- as.numeric(y) - as.numeric(x)
  d <- d[!is.na(d)]
  if (length(d) == 0) return(NA_real_)
  median(as.vector(outer(d, d, "+")) / 2)
}

# ---------------------------------------------------------------------------
# Bootstrap percentile CI for a statistic computed on paired data
# ---------------------------------------------------------------------------
boot_paired_ci <- function(x, y, stat = c("mean", "median", "r"), B = 10000,
                           seed = 20261126, conf = 0.95) {
  stat <- match.arg(stat)
  x <- as.numeric(x); y <- as.numeric(y)
  n <- length(x)
  set.seed(seed)
  vals <- numeric(B)
  for (b in seq_len(B)) {
    idx <- sample.int(n, n, replace = TRUE)
    xb <- x[idx]; yb <- y[idx]
    vals[b] <- switch(stat,
      mean = mean(yb - xb),
      median = median(yb - xb),
      r = rank_biserial(xb, yb)
    )
  }
  stats::quantile(vals, probs = c((1 - conf) / 2, 1 - (1 - conf) / 2),
                  na.rm = TRUE, names = FALSE)
}

# ---------------------------------------------------------------------------
# Comprehensive paired summary: descriptives, exact p, rank-biserial,
# mean difference CI, median difference bootstrap CI, HL estimate.
# ---------------------------------------------------------------------------
paired_summary <- function(x, y, label = NA_character_, B = 10000,
                           seed = 20261126) {
  stopifnot(length(x) == length(y), length(x) >= 1)
  d <- as.numeric(y) - as.numeric(x)
  n <- length(d)
  tt <- if (n >= 2 && stats::sd(d) > 0) stats::t.test(y, x, paired = TRUE) else NULL
  ex <- exact_wilcox_paired(x, y)
  med_ci <- boot_paired_ci(x, y, "median", B, seed)
  r_ci <- boot_paired_ci(x, y, "r", B, seed)
  data.frame(
    label = label,
    n_pairs = n,
    n_nonzero = ex$n,
    mean_A = mean(x), sd_A = stats::sd(x),
    median_A = stats::median(x),
    q1_A = unname(stats::quantile(x, .25)), q3_A = unname(stats::quantile(x, .75)),
    mean_B = mean(y), sd_B = stats::sd(y),
    median_B = stats::median(y),
    q1_B = unname(stats::quantile(y, .25)), q3_B = unname(stats::quantile(y, .75)),
    mean_diff = mean(d), sd_diff = stats::sd(d),
    mean_diff_ci_low = if (!is.null(tt)) tt$conf.int[1] else NA_real_,
    mean_diff_ci_high = if (!is.null(tt)) tt$conf.int[2] else NA_real_,
    median_diff = stats::median(d),
    median_diff_ci_low = med_ci[1],
    median_diff_ci_high = med_ci[2],
    hl_estimate = hodges_lehmann(x, y),
    p_exact = ex$p,
    r_rank_biserial = ex$r,
    r_ci_low = r_ci[1],
    r_ci_high = r_ci[2],
    test_method = ex$method,
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Cronbach's alpha and Feldt CI using psych::alpha
# ---------------------------------------------------------------------------
cronbach_alpha <- function(mat) {
  mat <- as.data.frame(mat)
  a <- suppressWarnings(psych::alpha(mat, check.keys = FALSE))
  data.frame(
    n_rows = nrow(mat), n_items = ncol(mat),
    alpha = as.numeric(a$total$raw_alpha),
    ci_low = as.numeric(a$feldt$lower),
    ci_high = as.numeric(a$feldt$upper),
    average_r = as.numeric(a$total$average_r),
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Two-way random-effects ICCs (absolute agreement and consistency) using
# psych::ICC. Rows = targets (responses), columns = raters.
# ---------------------------------------------------------------------------
icc_2way <- function(mat) {
  mat <- as.matrix(mat)
  ic <- suppressWarnings(psych::ICC(mat))
  res <- ic$results
  pick <- function(row) {
    data.frame(
      type = row,
      icc = as.numeric(res[row, "ICC"]),
      ci_low = as.numeric(res[row, "lower bound"]),
      ci_high = as.numeric(res[row, "upper bound"]),
      F = as.numeric(res[row, "F"]),
      df1 = as.numeric(res[row, "df1"]),
      df2 = as.numeric(res[row, "df2"]),
      p = as.numeric(res[row, "p"]),
      stringsAsFactors = FALSE
    )
  }
  out <- do.call(rbind, lapply(c("Single_random_raters", "Average_random_raters",
                                 "Single_fixed_raters", "Average_fixed_raters"), pick))
  out$n_targets <- nrow(mat); out$n_raters <- ncol(mat)
  out
}

# ---------------------------------------------------------------------------
# Kendall's coefficient of concordance (tie-corrected) using irr::kendall
# ---------------------------------------------------------------------------
kendall_w <- function(mat) {
  mat <- as.matrix(mat)
  k <- suppressWarnings(irr::kendall(mat, correct = TRUE))
  data.frame(
    n_targets = nrow(mat), n_raters = ncol(mat),
    W = as.numeric(k$value),
    chi_square = as.numeric(k$statistic),
    df = nrow(mat) - 1,
    p = as.numeric(k$p.value),
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Variance components from a two-way random-effects ANOVA (responses x raters)
# ---------------------------------------------------------------------------
variance_components <- function(mat) {
  mat <- as.matrix(mat)
  n <- nrow(mat); k <- ncol(mat); grand <- mean(mat)
  msr <- k * sum((rowMeans(mat) - grand)^2) / (n - 1)
  msc <- n * sum((colMeans(mat) - grand)^2) / (k - 1)
  sse <- sum((mat - rowMeans(mat) - rep(colMeans(mat), each = n) + grand)^2)
  mse <- sse / ((n - 1) * (k - 1))
  s2_target <- max(0, (msr - mse) / k)
  s2_rater <- max(0, (msc - mse) / n)
  s2_error <- mse
  total <- s2_target + s2_rater + s2_error
  data.frame(
    component = c("Response (target)", "Rater (evaluator)", "Residual"),
    variance = c(s2_target, s2_rater, s2_error),
    percent = c(s2_target, s2_rater, s2_error) / total * 100,
    MSR = msr, MSC = msc, MSE = mse,
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# Author-defined descriptive quality bands, with non-overlapping intervals.
# ---------------------------------------------------------------------------
quality_band <- function(pct) {
  cut(pct,
      breaks = c(-Inf, 25, 50, 75, 90, Inf),
      labels = c("Poor", "Average", "Good", "Very good", "Excellent"),
      right = TRUE, include.lowest = TRUE)
}

# ---------------------------------------------------------------------------
# Formatting helpers
# ---------------------------------------------------------------------------
fmt_p <- function(p, digits = 3) {
  ifelse(is.na(p), NA_character_,
         ifelse(p < .001, "<.001", sub("^0", "", formatC(p, format = "f", digits = digits))))
}
fmt_num <- function(x, digits = 2) {
  ifelse(is.na(x), NA_character_, formatC(x, format = "f", digits = digits))
}
fmt_ci <- function(lo, hi, digits = 2) {
  paste0(fmt_num(lo, digits), " to ", fmt_num(hi, digits))
}
