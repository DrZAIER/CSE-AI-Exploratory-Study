# Reproducibility report

## 1. Environment

- **R version:** 4.6.1 (2026-06-24 ucrt), Windows.
- **Packages:** haven 2.5.5, dplyr 1.2.1, tidyr 1.3.2, readr 2.2.0, psych 2.6.9, irr 0.85,
  lme4 2.0-6, lmerTest 3.2-1, ggplot2 4.0.3, scales 1.4.0, stringr 1.6.0, and dependencies.
- Full session record: `Results/session_info.txt`; package list: `Results/package_versions.csv`.
- Dependency specification: `renv.lock`.
- The original analysis used IBM SPSS 24 and R 4.3.1. The reanalysis was conducted in R 4.6.1,
  with SPSS 24 only as a cross-check. The originally reported values were reproduced within rounding.

## 2. How to run

### Public workflow

From the repository root:

```r
source("run_all_public.R")
```

This starts from `Anonymised_Dataset/scores_long.csv` (or `data/processed/scores_long.csv` in the
project layout), rebuilds all derived scores, runs all analyses, and regenerates tables, figures,
and results. Expected runtime is about one minute.

### Full workflow

If the original SPSS file is available at `data/raw/Sans titre3.sav`:

```r
source("run_all.R")
```

This additionally validates the raw SPSS structure and rebuilds the private evaluator
characteristics. It also runs the optional response-length extraction if
`Manuscript_anonymous.pdf` and Python/PyMuPDF are available.

### Optional response-length extraction

```bash
python Analysis_Scripts/word_counts.py
```

Requires Python 3 and PyMuPDF. The script reads the submitted PDF without modifying it and writes
`Results/response_length_estimates.csv` and `Results/response_length_summary.csv`.

## 3. Reproduction audit

The script `analysis/03b_reproduction_check.R` compares 89 values reported in the submitted
manuscript with values recomputed from the SPSS dataset. **All 89 values matched within rounding**
in the full workflow (see `Results/reproduction_check.csv`). The public workflow reproduces 88 of
89 checks because the private evaluator experience variable used for the Table 1 median-experience
check is withheld; all statistical results are reproduced.

The audit covers:

- Table 1 percentages and median experience;
- all 14 evaluator means in Table 2;
- Table 3 medians, exact p-values, and rank-biserial correlations;
- Table 4 thematic medians;
- Table 5 thematic exact p-values and rank-biserial correlations;
- Table 6 alpha, ICCs, and confidence intervals.

## 4. Discrepancies identified and resolved

| Issue | Submitted manuscript | Verified value | Resolution |
|---|---|---|---|
| Unit of analysis | Evaluator-level means (n = 7) presented as the primary comparison | Reproduced exactly | Retained as secondary; question-level analysis (n = 8) added as primary |
| Wilcoxon method | Not specified | Exact two-sided sign-flip distribution with midranks; e.g. overall p = .484375 | Methods now state the exact method, ties, zeros, and enumeration |
| Thematic multiplicity | Bonferroni threshold .00625 presented as attainable | Minimum exact p with 7 non-zero pairs = .015625 | Thematic comparisons recast as exploratory; smallest attainable p reported |
| Table 1 psychiatrists | 5/7 reported as 72% | 71.4% | Corrected to 71.4% |
| Table 2 quality bands | Bands based on median percentages (R02/R06 "Excellent") | Mean-based percentages; R02/R06 "Very good" | Bands now computed from mean percentages, consistent with displayed % |
| Table 3 labels | Overall score under a "/5" heading | Overall is /25; dimensions are /5 | Separated scales and raw vs median percentages |
| Table 5 paired n | Not shown | 7 raters per theme; non-zero n varies (3–7) | Added n and non-zero n |
| Reference metadata | Multiple author-name errors (Degen, Bergam, Latt, etc.) | Crossref/publisher/arXiv records | Corrected; Wei et al. removed; Kim labelled preprint |
| Alpha interpretation | Implied a unified quality construct | Alpha .964 is internal consistency only; ICC(2,1) .044 | Text rewritten; ICCs and variance components foregrounded |

## 5. Numerical results

- Primary question-level overall: median 18.43 vs 18.29; mean difference −0.36 (95% CI −2.83 to
  2.12); exact p = 1.00; rank-biserial r = 0.00.
- Secondary evaluator-level overall: median 18.75 vs 19.38; mean difference −0.36 (95% CI −1.50 to
  0.79); exact p = .484; r = −0.32.
- Alpha .964 (95% CI .952–.973); ICC(2,1) .044 (−.004 to .161); ICC(2,k) .244 (−.026 to .573);
  ICC(3,1) .127; ICC(3,k) .504; Kendall's W .254 (χ²(15) = 26.67, p = .032).
- Variance components: response 4.4%, rater 65.2%, residual 30.4%.
- Thematic Q2 exact p = .047; Q4 exact p = .062; neither survives Bonferroni correction and the
  threshold is unattainable.

## 6. Output map

| Output | Location |
|---|---|
| Manuscript Tables 1–6 | `Tables/Table1...Table6*.csv` |
| Supplementary Tables S1–S8 | `Tables/TableS*.csv` |
| Figures 1–6 | `Figures/Figure*.pdf` and `.png` |
| Primary/secondary analyses | `Results/primary_question_level_analysis.csv`, `Results/secondary_evaluator_level_analysis.csv` |
| Thematic comparisons | `Results/thematic_comparisons.csv` |
| Reliability | `Results/reliability_*.csv`, `Results/alpha_*.csv` |
| Sensitivity | `Results/leave_one_*.csv`, `Results/sensitivity_*.csv`, `Results/influence_analysis.csv` |
| Mixed models | `Results/mixed_models.csv`, `Results/mixed_model_M5_terms.csv` |
| Data quality | `Results/data_quality_report.csv`, `Results/score_construction_check.csv` |
| Reproduction audit | `Results/reproduction_check.csv` |
| Citation audit | `Results/citation_audit.csv` |
| Run manifest | `Results/run_manifest.csv` |

## 7. Known limitations of the package

- The original SPSS file is not included in the public release; the public workflow starts from the
  de-identified long-format dataset. The full workflow requires controlled access to the original
  file.
- Table 1 (evaluator characteristics) is not regenerated in the public workflow because individual
  demographics are withheld to protect the anonymity of a seven-person panel. The aggregate table is
  provided in `Tables/Table1_evaluator_characteristics.csv`; all inferential results are fully
  reproducible without it.
- Response-length counts are approximate whitespace-delimited Arabic tokens extracted from the PDF
  text layer; they are not formal morphological counts.
- R 4.6.1 was used, not the originally reported R 4.3.1. The package versions are recorded.
- The public repository is https://github.com/DrZAIER/CSE-AI-Exploratory-Study; the Zenodo archive DOI is 10.5281/zenodo.24687008.

## 8. Conclusion

An independent researcher can reproduce every reported descriptive statistic, exact p-value,
effect size, confidence interval, reliability estimate and sensitivity analysis from the supplied
de-identified data and scripts. The reproduction audit matched all 89 audited values within
rounding.
