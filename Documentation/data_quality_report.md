# Data quality report

## 1. Source and structure

- Source: `Sans titre3.sav` (original SPSS file; read-only).
- Raw dimensions: 7 evaluator rows × 95 columns.
- Score blocks: 8 question blocks × 10 columns (5 dimensions × 2 conditions), plus 6 demographic
  columns, 8 layout separators, and 1 evaluator impression item.
- After reshaping: **560 dimension-level ratings** = 7 raters × 8 questions × 2 conditions × 5
  dimensions.
- **112 rater–response total scores** = 7 raters × 16 generated responses.
- **16 generated responses** = 8 questions × 2 conditions.
- **No missing ratings.**

## 2. Automated checks

The full check table is in `Results/data_quality_report.csv`. All checks passed.

| Check | Expected | Observed | Pass |
|---|---|---|---|
| Raw rows | 7 | 7 | Yes |
| Raw columns | 95 | 95 | Yes |
| Score columns | 80 | 80 | Yes |
| Condition A columns per block | 5 | 5 each | Yes |
| Condition B columns per block | 5 | 5 each | Yes |
| Long-format rows | 560 | 560 | Yes |
| Missing scores | 0 | 0 | Yes |
| Score range | 1–5 | 1–5 | Yes |
| Integer scores | all | all | Yes |
| Unique raters | 7 | 7 | Yes |
| Unique questions | 8 | 8 | Yes |
| Unique conditions | 2 | 2 | Yes |
| Unique dimensions | 5 | 5 | Yes |
| Unique responses | 16 | 16 | Yes |
| Duplicate rater–question–condition–dimension rows | 0 | 0 | Yes |
| Each rater × question × condition cell has 5 dimensions | 5 | 5 for all 112 cells | Yes |
| Each response has 7 raters × 5 dimensions | 35 | 35 | Yes |
| Each rater scored all 16 responses × 5 dimensions | 80 | 80 | Yes |

## 3. Score construction checks

- Total score range: 5–25.
- Total percentage: `((total − 5) / 20) × 100`; 5 → 0%, 25 → 100%.
- Dimension percentage: `((score − 1) / 4) × 100`; 1 → 0%, 5 → 100%.
- Total percentage equals the mean of the five dimension percentages (max absolute difference
  < 1e-10).
- Quality-band labels: Poor, Average, Good, Very good, Excellent.
- No missing bands.
- Bands were operationalised without gaps: ≤25, >25–50, >50–75, >75–90, >90–100.

## 4. Data anomalies

- The raw SPSS file uses Arabic Presentation Forms and some non-UTF-8 bytes in variable labels.
  The analysis uses the numeric score columns and position-based block parsing; it does not rely on
  the text labels.
- The eight `Domaine1`–`Domaine8` separator columns are empty by design; they are not data.
- The final raw column is an evaluator impression item ("Response 1 seemed better / Response 2
  seemed better / Uncertain"). It is not part of the QAMAI scores and is not included in the public
  score dataset.

## 5. Anonymisation checks

- The public dataset contains only `rater_id` (R01–R07), design variables, dimension, score, and
  derived totals.
- No names, e-mail addresses, demographic variables, or identification key are present.
- The private evaluator-characteristics file is excluded from the public package.
- The rater codes are arbitrary and not linked to the original row order in any public file.
- Re-identification risk from the score patterns alone is low, but the small panel means that the
  data should not be linked to any external list of Tunisian clinical sexologists.

## 6. Conclusion

The dataset is complete, internally consistent, and suitable for the planned paired analyses. No
invalid values, duplicates, or unreported exclusions were found. The only values excluded from the
exact Wilcoxon tests are zero paired differences, as required by the sign-rank procedure; the
number of non-zero pairs is reported for every comparison.
