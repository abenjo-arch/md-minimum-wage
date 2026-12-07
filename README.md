# Did Maryland's $15 Minimum Wage Cost Restaurant Jobs?

A difference-in-differences study of Maryland's January 2024 minimum wage increase ($13.25 → $15.00), comparing restaurant wages and employment in Maryland and Pennsylvania border counties. Pennsylvania stayed at $7.25.

**📄 [Read the full write-up](writeup.md)**

## Findings

| Restaurants (NAICS 722) | Basic model | With county trends (preferred) |
|---|---|---|
| **Wages** | **+2.3%** (p = 0.04) | **+5.1%** (p = 0.01) |
| **Employment** | −2.7% (p = 0.11) | +1.1% (p = 0.51) |

- Restaurant wages rose about **2–5%** relative to Pennsylvania.
- **No statistically significant effect on employment.**
- The basic model also "finds" an 11.7% job loss in finance and insurance (a placebo industry), which points to pre-existing county trends. County-specific trends remove it, so that model is preferred.
- A permutation test over all 12,870 possible county assignments gives nearly the same p-values as clustered standard errors.

![Event study: restaurant wages](output/5_event_study_wages.png)
![Event study: restaurant employment](output/6_event_study_employment.png)

## Design

- **Treatment:** 8 Maryland counties bordering Pennsylvania
- **Comparison:** 8 Pennsylvania counties bordering Maryland (Fulton County dropped: data suppressed)
- **Data:** BLS Quarterly Census of Employment and Wages, 2021 Q1 – 2026 Q2, 352 county-quarters
- **Model:** `log(outcome) ~ MD × post | county + quarter`, standard errors clustered by county
- **Checks:** event study, county-specific trends, permutation test, placebo industry (finance, NAICS 52)

Follows the border-comparison approach of Card & Krueger (1994) and Dube, Lester & Reich (2010).

## Reproduce

Requires R with `fixest` and `ggplot2`.

```bash
Rscript R/01_download_data.R        # downloads restaurant data from BLS (~16 MB)
Rscript R/01_download_data.R 52     # finance data for the placebo (~19 MB)
Rscript R/02_explore.R              # charts 1–4
Rscript R/03_did.R                  # regressions and event studies
Rscript R/04_checks.R               # permutation test and placebo
```

Raw BLS files aren't stored in this repository; step 1 downloads them. The cleaned county datasets are in `data/clean/`.

## Files

```
R/01_download_data.R   download QCEW files, keep border counties
R/02_explore.R         MD vs. PA trend charts
R/03_did.R             difference-in-differences + event studies
R/04_checks.R          permutation test + placebo industry
data/clean/            cleaned county-quarter datasets
output/                charts and result tables
writeup.md             full report
```
