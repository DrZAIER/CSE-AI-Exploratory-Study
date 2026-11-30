# Retrospective statistical analysis plan

**Status.** This document records the analysis plan adopted for the **revision** after the original
submitted analysis had been reproduced from the SPSS dataset. It is **not** a prospectively
registered statistical analysis plan. The original study did not have a public SAP. The plan is
reported retrospectively so that the revised choices and their rationale are transparent.

## 1. Data structure

- 7 evaluators × 8 questions × 2 conditions × 5 dimensions = 560 dimension-level ratings.
- 16 generated responses (8 questions × 2 conditions), each rated by all 7 evaluators.
- Complete data; no missing ratings.
- Total QAMAI score = sum of the five 1-5 agreement ratings (1 = strongly disagree; 5 = strongly agree; range 5-25).
- Evaluators are a convenience panel of seven clinical sexologists in Tunisia; questions are a
  fixed set of eight clinician-developed Arabic CSE questions.

## 2. Estimands and units of analysis

The study asks whether the two prompting conditions differ in **expert-rated quality** for the eight
question–response pairs. Seven ratings of the same response are repeated judgments, not independent
generations. Therefore:

- **Primary estimand:** the average within-question difference between Condition B and Condition A
  across the eight question-level mean total scores. Unit: question–response pair (n = 8).
- **Secondary estimand:** the average within-evaluator difference between conditions across the
  seven evaluator-level mean total scores. Unit: evaluator (n = 7). This reproduces the original
  approach and answers a different question (evaluator-level average assessment).
- **Thematic estimands:** within-question differences using the seven paired rater totals. Unit:
  rater within question (n = 7 per theme). These are exploratory.
- **Dimension estimands:** question-level paired means for each of the five dimensions (n = 8).
  These are secondary and exploratory.

The study does **not** estimate generation-to-generation variability, because only one output was
generated per question and condition.

## 3. Primary analysis

For each question q and condition c, compute the mean of the seven raters' total scores:
`M_qc = (1/7) Σ_r total_rqc`. The eight paired differences are `D_q = M_qB − M_qA`.

- Two-sided **exact Wilcoxon signed-rank test** with midranks.
- Zero differences are dropped; the number of non-zero pairs is reported.
- The exact null distribution is enumerated over all 2^8 = 256 sign assignments. This handles tied
  absolute differences and is exact conditional on the observed ranks.
- Effect size: paired rank-biserial correlation `r = (W+ − W−)/(W+ + W−)`; positive values favour B.
- Mean difference with 95% CI from the paired t distribution.
- Median difference with 95% bootstrap percentile CI (10,000 resamples, seed 20261126).
- Hodges–Lehmann estimate of the median paired difference.

## 4. Secondary analysis

For each evaluator r and condition c, compute the mean total across the eight questions. Then apply
the same exact paired test and effect-size calculations to the seven paired means. This is the
analysis used in the submitted manuscript; it is retained for comparability, not as the primary
test.

## 5. Dimension analyses

For each dimension, compute the eight question-level means per condition and apply the same paired
analysis. These are secondary and exploratory. Holm-adjusted p-values for the five dimensions are
reported in Table S1; the overall comparison is the single primary test.

## 6. Thematic analyses and multiplicity

For each of the eight themes, use the seven paired rater totals and apply the exact paired test.
Report:

- exact unadjusted p-value;
- Bonferroni-adjusted p-value (`min(1, 8 × p)`) for transparency;
- the smallest attainable two-sided exact p-value for that theme (`2 / 2^n_nonzero`);
- the number of paired and non-zero observations;
- median and mean differences with 95% CIs;
- rank-biserial correlation.

With seven non-zero pairs, the smallest attainable exact p-value is .015625, which exceeds the
Bonferroni threshold of .00625. With fewer non-zero pairs, the minimum is larger. Therefore **no
thematic comparison can be significant after Bonferroni correction**, regardless of the observed
ranks. The thematic analyses are descriptive/exploratory and are not used to declare significance.

## 7. Reliability

- **Cronbach's alpha:** 112 rater–response vectors (7 raters × 16 responses), each with five
  dimension scores. 95% CI by Feldt's method. Alpha is interpreted as internal consistency, not
  validity or unidimensionality.
- **ICC:** 16 responses × 7 raters total-score matrix. Two-way random-effects model:
  - ICC(2,1): single rater, absolute agreement;
  - ICC(2,k): average of k = 7 raters, absolute agreement;
  - ICC(3,1), ICC(3,k): consistency-based coefficients.
- **Kendall's W:** tie-corrected coefficient of concordance.
- **Variance components:** response, rater, and residual variance from the same two-way matrix.
- **Sensitivity:** exclude each rater in turn; report alpha, ICCs, and W. Retain all seven raters
  in the primary analysis.

## 8. Sensitivity analyses

- Leave-one-rater-out: repeat the primary (question-level) and secondary (evaluator-level) overall
  comparisons after excluding each rater.
- Leave-one-question-out: repeat the secondary evaluator-level comparison and the question-level
  comparison after excluding each question.
- Mixed-effects models with crossed random intercepts for question and rater (112 total scores);
  a model with a random slope for condition by question; a dimension-adjusted model on the 560 item
  ratings; and a condition × dimension interaction model. These are sensitivity analyses, not the
  primary test.
- Standardised and rank-based agreement: within-rater z-scores and within-rater ranks, followed by
  ICC and Kendall's W.

## 9. Missing data

No missing ratings; no imputation. Zero paired differences are excluded from the sign-rank
procedure as required, and the number of non-zero pairs is reported.

## 10. Software and reproducibility

- R 4.6.1 (2026-06-24) primary; IBM SPSS 24 used only as a cross-check. The original analysis used IBM SPSS 24 and R 4.3.1. Packages recorded in `renv.lock` and `Results/package_versions.csv`.
- Fixed seed 20261126 for bootstrap procedures.
- Scripts use relative paths and stop with informative errors if mandatory files or variables are
  missing.
- The analysis reproduces all 89 audited values from the submitted manuscript within rounding.

## 11. Deviations from the submitted analysis

| Submitted analysis | Revised analysis | Reason |
|---|---|---|
| Evaluator-level paired means (n = 7) as primary | Question-level paired means (n = 8) as primary; evaluator-level retained as secondary | The question–response pair is the unit to which the condition was applied; seven ratings are repeated judgments, not independent generations |
| Wilcoxon p-values reported without exact/asymptotic specification | Exact sign-flip distribution with midranks; ties and zeros documented | Transparency and reproducibility |
| Thematic p-values interpreted with Bonferroni threshold .00625 | Thematic comparisons exploratory; threshold shown to be unattainable | With 7 non-zero pairs the minimum exact p is .015625 |
| Alpha interpreted alongside a "unified quality construct" | Alpha interpreted only as internal consistency; ICCs and variance components foregrounded | Alpha does not establish validity or unidimensionality |
| No sensitivity analysis excluding R07 | Leave-one-rater-out sensitivity, with R07 retained in the primary analysis | Reviewer request and robustness |
| Quality bands presented as interpretable tiers | Bands labelled author-defined descriptive categories; gap-free intervals | No validated external thresholds |
| "Complete blinding" | "Masking of condition labels"; source-list and order uncertainties acknowledged | Condition B source lists and style may have revealed the condition |
| "No measurable benefit" | "No statistically significant difference was detected" | A non-significant result does not establish equivalence or absence of benefit |

## 12. Limitations of the analysis

- Eight questions and seven raters impose real inferential limits; exact tests have limited
  resolution and confidence intervals are wide.
- The panel is a small convenience sample; the ICCs are imprecise.
- The primary analysis averages over raters; the low ICC means the average is a panel-level
  description, not a stable measurement.
- The design cannot separate prompt effects from generation-to-generation variability.
- The thematic analyses are exploratory and cannot support confirmatory claims.
