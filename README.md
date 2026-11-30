# Quality of ChatGPT Responses to Comprehensive Sexuality Education Questions in Arabic

## An exploratory expert evaluation in Tunisia — reproducibility package

This repository contains the de-identified data, analysis code, tables, figures and documentation for the revised manuscript:

> **Quality of ChatGPT Responses to Comprehensive Sexuality Education Questions in Arabic: An Exploratory Expert Evaluation in Tunisia**
> Samir Samaâli, Talel Badri, Fares Jaballah, and Firas Zaier
> *Sex Education* (Taylor & Francis), Submission ID 261186591.

The package supports reproduction of every descriptive statistic, hypothesis test, effect size, confidence interval, reliability estimate and sensitivity analysis reported in the revised manuscript.

---

## 1. What the study did

- Eight comprehensive sexuality education (CSE) questions, one per UNESCO domain, were developed in Modern Standard Arabic and reviewed by Tunisian child and adolescent psychiatrists.
- ChatGPT (free web interface, 20 March 2026) generated **one response per question under each of two prompting conditions**: question-only (A) and role-and-constraint (B). OpenAI's release documentation identifies GPT-5.3 Instant as the model available to all users in ChatGPT from 3 March 2026 and as the documented Free-tier default on the collection date; GPT-5.2 remained available only to paid users in the model picker, and GPT-5.4 mini was available to Free and Go users from 18 March only through the Thinking feature. No session-level label was captured and the study does not claim one. The response body was limited to 100 words.
- Seven clinical sexologists rated the 16 anonymised responses on five French QAMAI items (accuracy/up-to-dateness, clarity, relevance, coverage/uncertainty, usefulness), each on a 1–5 agreement scale (1 = strongly disagree; 5 = strongly agree; total 5–25).
- The design is an **exploratory paired comparison of 16 specific outputs**, not a general test of prompt-engineering effectiveness. The seven ratings of a response are repeated judgments, not independent generations.

## 2. Data

The analysis uses **560 dimension-level ratings** (7 raters × 8 questions × 2 conditions × 5 dimensions). The dataset is complete: there are no missing ratings. Scores are integers from 1 to 5.

The public dataset contains **no names, e-mail addresses, demographic characteristics, or identification key**. Evaluators are identified only as R01–R07. Some derived summary files include a numeric `rater` code; it is a simple recode of `rater_id` and contains no additional information. The original SPSS file (`Sans titre3.sav`) is retained locally by the authors and is **not** included here, because its evaluator-level professional characteristics could facilitate re-identification in a seven-person panel. The de-identified long-format dataset contains everything needed to reproduce the statistical results.

Files in `Anonymised_Dataset/`:

| File | Rows | Description |
|---|---:|---|
| `scores_long.csv` | 560 | One row per rater × response × dimension; the primary analysis file |
| `scores_wide.csv` | 112 | One row per rater × response, with the five dimensions and total |
| `response_scores.csv` | 112 | Response-level totals, normalised percentages and descriptive bands |
| `question_summary.csv` | 16 | Descriptive summary by question and condition |
| `evaluator_summary.csv` | 14 | Descriptive summary by evaluator and condition (no demographics) |
| `dimension_summary_*.csv` | — | Dimension-level descriptive summaries |

`Data_Dictionary.csv` documents every variable.

## 3. How to reproduce

### Public workflow (recommended)

Requirements: R ≥ 4.2 (tested on R 4.6.1), with `haven`, `dplyr`, `tidyr`, `readr`, `psych`, `irr`, `lme4`, `lmerTest`, `ggplot2`, `scales`, `stringr`.

From the repository root:

```r
source("run_all_public.R")
```

This starts from `data/processed/scores_long.csv`, rebuilds all derived scores, runs all analyses, and regenerates tables and figures in `outputs/`. Expected runtime is about one minute on a standard laptop. A log is written to `logs/`.

### Full workflow (with the original SPSS file, controlled access)

If the original `Sans titre3.sav` is available in `data/raw/`:

```r
source("run_all.R")
```

This additionally validates the raw SPSS structure and rebuilds the private evaluator-characteristics file. The private file is **not** part of the public release.

### Response-length estimates (optional)

`analysis/word_counts.py` estimates response-body length from the Arabic text layer of the submitted Appendix 4 PDF. It requires Python 3 and PyMuPDF. The script does not modify the source PDF. If the PDF is not available, the R workflow skips this step.

## 4. Outputs

- `Tables/` — manuscript Tables 1–6 and Supplementary Tables S1–S8 (CSV).
- `Figures/` - Figures 1-6 (PDF and PNG). Supplementary Figures S1-S4 are provided in the separate `Supplementary_Figures_S1_S4.pdf` submission file.
- `Results/` — all numerical results, sensitivity analyses, mixed models, reliability estimates, data-quality checks, citation audit and the reproduction audit.
- `Documentation/` — data dictionary, retrospective statistical analysis plan, data-quality report, reproducibility report, reference audit and response-length method.

Key results are also summarised in `Documentation/reproducibility_report.md`.

## 5. Statistical approach (summary)

- **Primary analysis:** eight question-level paired means (each averaging the seven raters), exact two-sided Wilcoxon signed-rank test with midranks and enumeration of all 2^8 sign assignments; paired mean difference with 95% CI; rank-biserial correlation.
- **Secondary analysis:** seven evaluator-level paired means (the original approach), exact test and effect size.
- **Thematic comparisons:** seven paired rater totals per theme; exact p-values and Bonferroni-adjusted p-values are reported for transparency, but the Bonferroni threshold of .00625 is **unattainable** with seven non-zero pairs (minimum exact p = .015625). These comparisons are exploratory.
- **Reliability:** Cronbach's alpha on 112 rater–response vectors × five dimensions; ICC(2,1) and ICC(2,k) on the 16 responses × seven raters total-score matrix; consistency ICCs; Kendall's W; variance components; leave-one-rater-out sensitivity.
- **Sensitivity:** leave-one-rater-out, leave-one-question-out, mixed-effects models with crossed random effects for question and rater, and standardised/rank-based agreement.

## 6. Software and reproducibility

- R 4.6.1 (2026-06-24), tested on Windows.
- The original analysis used IBM SPSS 24 and R 4.3.1; the revision used R 4.6.1 with SPSS 24 only as a cross-check. The full workflow reproduced **all 89 audited values** from the submitted manuscript within rounding (see `Results/reproduction_check.csv`). The public workflow reproduces **88 of 89** checks because it does not have the private evaluator experience variable used for the Table 1 median-experience check; all statistical results are reproduced.
- `renv.lock` records the package versions used. `Results/session_info_public.txt` and `Results/package_versions.csv` provide the full session record.
- Random procedures (bootstrap confidence intervals) use the fixed seed `20261126`.
- Scripts use relative paths and stop with informative errors if mandatory files or variables are missing.

## 7. What this package does **not** contain

- The original SPSS file (retained locally).
- Individual evaluator demographics or any identification key.
- The full Arabic response texts (these are in the separate Appendix 4 PDF, because the Arabic text layer is not reliably Unicode-mapped).
- Any claim that the responses are safe or educationally adequate for adolescents: safety and safeguarding were not measured.

## 8. Citation

If you use this package, please cite the manuscript and the repository. See `CITATION.cff`. The repository is available at https://github.com/DrZAIER/CSE-AI-Exploratory-Study. A DOI will be assigned when the archive is deposited on Zenodo; no DOI is claimed here.

## 9. Licence

- Code: MIT (`LICENSE`).
- Data and documentation: CC BY 4.0 (`DATA_LICENSE.md`).
- The authors have approved these licences. Code and de-identified data are available in the GitHub repository; a Zenodo archive and DOI are pending.

## 10. Contact

Correspondence: Firas Zaier, zaier.firas@gmail.com.
