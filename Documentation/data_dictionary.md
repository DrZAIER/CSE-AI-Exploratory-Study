# Data dictionary

This document describes the de-identified analysis dataset. The machine-readable version is
`Data_Dictionary.csv`. The original SPSS file (`Sans titre3.sav`) is retained locally and is not
part of the public release.

## Data provenance

- Original file: `Sans titre3.sav` (7 evaluator rows × 95 columns; wide format).
- After import and reshaping: **560 dimension-level ratings** = 7 raters × 8 questions × 2 conditions × 5 dimensions.
- **112 rater–response total scores** = 7 raters × 16 generated responses.
- **16 generated responses** = 8 questions × 2 conditions.
- No missing ratings; all scores are integers from 1 to 5.

## Anonymisation

The public dataset contains no names, e-mail addresses, demographic characteristics, or
identification key. Evaluators are identified only as `R01`–`R07`. The numeric `rater` column and
the private evaluator-characteristics file are not included in the public release. The rater codes
are arbitrary and are not linked to the original row order in any public file.

## Files

### `scores_long.csv` (560 rows)

One row per rater × response × dimension.

| Variable | Description | Values |
|---|---|---|
| `rater_id` | Anonymised evaluator code | R01–R07 |
| `question_id` | Question code | Q1–Q8 |
| `domain` | UNESCO CSE domain | 8 domains |
| `core_topic` | Core topic within the domain | 8 topics |
| `age_tier` | Age tier as specified in the original protocol | 10–12, 12–15, 15–19 years |
| `condition` | Prompting condition | A = question-only; B = role-and-constraint |
| `condition_label` | Descriptive condition label | Question-only; Role-and-constraint |
| `response_id` | Unique generated response | Q1_A ... Q8_B |
| `dimension` | QAMAI dimension | Accuracy; Clarity; Relevance; Completeness; Usefulness |
| `score` | QAMAI agreement rating | 1 = strongly disagree; 5 = strongly agree |
| `total` | Total QAMAI score (sum of five items) | 5–25 |
| `total_pct` | Normalised total: ((total − 5) / 20) × 100 | 0–100 |
| `quality_band` | Author-defined descriptive band | Poor; Average; Good; Very good; Excellent |

### `scores_wide.csv` (112 rows)

One row per rater × response. Columns: `rater_id`, `question_id`, `condition`, `response_id`,
`Accuracy`, `Clarity`, `Relevance`, `Completeness`, `Usefulness`, `total`, `total_pct`.

### `response_scores.csv` (112 rows)

Response-level totals with normalised percentages and descriptive bands.

### `question_summary.csv` (16 rows)

Descriptive summary by question and condition: mean, SD, median, IQR, minimum, maximum,
normalised mean and median, and descriptive band.

### `evaluator_summary.csv` (14 rows)

Descriptive summary by evaluator and condition. No demographic variables are included.

### `dimension_summary_evaluator.csv`, `dimension_summary_question.csv`

Dimension-level descriptive summaries by evaluator or question.

## Coding notes

- Condition A is question-only prompting; Condition B is role-and-constraint prompting.
- The five QAMAI dimensions are summed to a total score (5–25).
- Normalised total percentage: `((total - 5) / 20) * 100`.
- Normalised dimension percentage: `((score - 1) / 4) * 100`.
- Quality bands are author-defined descriptive categories, not validated thresholds:
  Poor ≤25%; Average >25–50%; Good >50–75%; Very good >75–90%; Excellent >90–100%.
- The 100-word ceiling applied to the response body. In Condition B, the reference list was
  excluded from the count.
- The age tiers overlap at ages 12 and 15; each question retained its originally assigned tier.
  The tiers are interpreted as approximate developmental bands, not exact intervals.

## Missing data

There are no missing ratings. The only excluded values in the exact Wilcoxon tests are zero paired
differences, as required by the sign-rank procedure. The number of non-zero pairs is reported for
every comparison.
