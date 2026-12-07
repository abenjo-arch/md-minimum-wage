# Maryland Minimum Wage Impact Study

*Personal resume project. Started 2026-12-07.*

## Question

When Maryland raised its minimum wage to **$15 on January 1, 2024**, did restaurant employment fall compared with nearby Pennsylvania, which stayed at **$7.25**?

## Why this design

- Follows **Card & Krueger (1994)**, who compared fast-food employment in New Jersey and Pennsylvania after NJ raised its minimum wage. Same idea, newer policy.
- **Border counties** are similar economies on either side of a line; mainly the policy differs.

### Treatment group: Maryland counties bordering Pennsylvania

| County | FIPS |
|---|---|
| Garrett | 24023 |
| Allegany | 24001 |
| Washington | 24043 |
| Frederick | 24021 |
| Carroll | 24013 |
| Baltimore County | 24005 |
| Harford | 24025 |
| Cecil | 24015 |

### Comparison group: Pennsylvania counties bordering Maryland

| County | FIPS |
|---|---|
| Fayette | 42051 |
| Somerset | 42111 |
| Bedford | 42009 |
| Fulton | 42057 |
| Franklin | 42055 |
| Adams | 42001 |
| York | 42133 |
| Lancaster | 42071 |
| Chester | 42029 |

## Data

**BLS Quarterly Census of Employment and Wages (QCEW)**, via its free open-data files.

- Industry: **NAICS 722, Food Services and Drinking Places** (restaurants and bars)
- Ownership: private sector only (`own_code = 5`)
- Period: 2021 Q1 to 2026 Q2 (22 quarters: 12 before the change, 10 after)
- Unit: county × quarter
- Outcomes: employment (average of the quarter's 3 months), average weekly wage, number of establishments

Source: `https://data.bls.gov/cew/data/api/{year}/{qtr}/industry/722.csv`

## Method: difference-in-differences

```
effect = (MD after − MD before) − (PA after − PA before)
```

In regression form (R, `fixest` package):

```
log(employment) ~ treated × post | county + quarter
```

- `treated` = Maryland county, `post` = 2024 Q1 or later
- County fixed effects absorb permanent differences between counties
- Quarter fixed effects absorb shocks hitting both states, like seasons or the economy
- Standard errors clustered by county

### Checks

1. **Wages first:** did average restaurant wages actually rise faster in MD after 2024? If not, the policy didn't bite and the employment result means little.
2. **Parallel trends:** plot MD vs. PA before 2024. They should move together. An "event study" version shows the effect quarter by quarter.
3. **Placebo:** run the same test on an industry with few minimum-wage workers. It should show no effect.

## Known limitations (put these in the write-up)

- **Maryland raised its minimum every year before 2024** ($11.75 in 2021, $12.50 in 2022, $13.25 in 2023). The 2024 step ($1.75) was larger, but the "before" period isn't policy-free.
- **Tipped minimum stayed at $3.63** in Maryland, so many servers weren't directly affected.
- **PA's legal minimum is $7.25, but real restaurant wages there are much higher.** The true gap between the states is smaller than $15 vs. $7.25.
- **Suppressed data:** BLS hides numbers for small counties when they could identify a business (`disclosure_code = "N"`). Some small counties may drop out.
- **Only 17 counties:** small sample, so estimates will be noisy. Say so.
- Border counties may differ in other ways (e.g., Baltimore County and Chester County are suburbs of big cities).

## Steps

| Step | What | File | Status |
|---|---|---|---|
| 1 | Download QCEW files, keep the 17 counties | `R/01_download_data.R` | ✅ Done 2026-12-07 |
| 2 | Explore: plot MD vs. PA employment and wages over time | `R/02_explore.R` | ✅ Done 2026-12-07 |
| 3 | Difference-in-differences regression + event study | `R/03_did.R` | ✅ Done 2026-12-07 |
| 4 | Placebo industry + small-sample (permutation) check | `R/04_checks.R` | ✅ Done 2026-12-07 |
| 5 | Write-up (3–5 pages, charts, limitations) | `writeup.md` | ✅ Draft 2026-12-07 (add name + GitHub link) |
| 6 | Optional: interactive dashboard | | |

## Notes from step 1 (2026-12-07)

- 374 county-quarters, 17 counties, 22 quarters downloaded.
- **Fulton County, PA** is suppressed from 2025 Q1 on (tiny county, ~280 restaurant jobs). Drop it, leaving **16 counties**.
- First raw look (16 counties, simple before/after averages, *not* the final answer):
  - Weekly wages: MD **+12.0%**, PA **+9.4%**. The policy seems to have raised wages, which is the first thing to confirm.
  - Employment: MD **+4.3%**, PA **+7.1%**. MD grew slower, but this ignores trends, seasons and county size.
- **Watch for COVID:** 2021 was still restaurant recovery. Check in step 2 whether starting the "before" period in 2022 changes things.
- Big counties (Baltimore County, Lancaster, Chester, York) dominate simple averages. The regression uses logs and county fixed effects to handle this.

## Notes from step 2 (2026-12-07)

Charts in `output/`. Each county measured against its own 2023 average, then averaged by state (16 counties).

Average MD − PA gap by year (percentage points vs. 2023):

| Year | Wages | Employment |
|---|---|---|
| 2021 | +1.5 | +2.2 |
| 2022 | +1.6 | +1.3 |
| 2023 | 0 | 0 |
| 2024 | **+3.2** | +0.3 |
| 2025 | **+3.5** | −2.1 |
| 2026 (Q1–Q2) | **+3.3** | **−4.7** |

- **Wages:** clear jump of about 3 points in 2024 that stays. The policy bit.
- **Employment:** roughly flat in 2024, then MD falls behind in 2025–26.
- **Pre-trend problem:** the employment gap was already drifting down before 2024 (about −0.9 points/year). If that drift just continued, it explains about −2.6 points by 2026, so maybe half the 2026 gap. Step 3 must deal with this (event study; try adding a county-specific trend as a robustness check).
- **Delay:** the employment gap opens a year after the wage jump. Could be slow adjustment (fewer new hires, closures), or something else happening in 2025. Worth discussing in the write-up.

## Notes from step 3 (2026-12-07)

Results in `output/did_results.txt`, `output/did_summary.csv`, and charts 5–6. 16 counties, 352 county-quarters, SEs clustered by county.

| Model | Effect | 95% CI | p |
|---|---|---|---|
| Wages | **+2.3%** | +0.3 to +4.4 | 0.04 |
| Wages + county trends | **+5.1%** | +1.7 to +8.6 | 0.01 |
| Employment | −2.7% | −5.8 to +0.4 | 0.11 |
| Employment + county trends | +1.1% | −2.1 to +4.5 | 0.51 |
| Employment, 2022 on | −2.2% | −5.3 to +0.9 | 0.18 |

**Event study** (baseline = 2023 average, not one quarter; 2023 Q4 alone was an unusual low point for wages):
- Wages: every post-2024 quarter is +1 to +5%, steady. Pre-period fails the parallel-trends test (p = 0.001), mostly due to noisy 2021 COVID-era quarters (2021 Q1 is +7%).
- Employment: passes the parallel-trends test (p = 0.73). After 2024, the estimate drifts down to about −4 to −5% by 2025 Q4–2026 Q2, but the confidence band includes 0.

**Bottom line so far:** the $15 minimum wage raised Maryland restaurant wages by roughly 2–5% relative to PA. There is **no statistically significant effect on employment**. Point estimates lean negative (about −2 to −3%) and grow over time, but they're not robust: adding county trends flips the sign. Consistent with much of the modern literature (small or no detectable job losses), but this sample is too small to rule out a modest negative effect.

**Watch:** only 16 clusters, so clustered SEs may be too small. Step 4 adds a permutation test to check this.

## Notes from step 4 (2026-12-07)

**Permutation test** (chart 7): every one of the 12,870 ways to label 8 of the 16 counties "Maryland". Uses the fact that on a balanced panel the step 3 regression equals a simple 2×2 difference of county averages (the script checks this).

| Outcome | Real effect | Permutation p | Clustered p (step 3) |
|---|---|---|---|
| Wages | +2.3% | **0.045** | 0.041 |
| Employment | −2.7% | **0.099** | 0.108 |

The small-sample check agrees with step 3: the wage effect holds up (only 582 of 12,870 fake assignments are as large); the employment effect does not reach 5% significance (1,276 of 12,870 are as large).

**Placebo** (finance & insurance, NAICS 52, same 16 counties):

| Model | "Effect" | 95% CI | p |
|---|---|---|---|
| Finance wages | −1.1% | −6.3 to +4.4 | 0.70 ✅ |
| Finance wages + county trends | −2.8% | −7.9 to +2.6 | 0.33 ✅ |
| Finance employment | **−11.7%** | −18.3 to −4.5 | **0.007 ❌** |
| Finance employment + county trends | +1.0% | −6.7 to +9.3 | 0.81 ✅ |

- The basic model **fails** the employment placebo: it finds a big "effect" in an industry the minimum wage shouldn't touch.
- Cause: Maryland border-county finance jobs were **already shrinking before 2024**, led by Baltimore County (≈21,800 in 2021 → 18,300 in 2023 → 15,900 in 2026), plus drops in Harford (2023→24) and Frederick (2026). A long decline, not a 2024 break.
- Adding county-specific trends removes it (+1.0%, p = 0.81).

**What this means for the restaurant result:** the basic model can mistake each county's existing path for a policy effect. The **county-trends model is the more credible main specification**. Under it:
- Restaurant wages: **+5.1%** (p = 0.01), significant
- Restaurant employment: **+1.1%** (p = 0.51), no detectable effect

The basic model's −2.7% restaurant employment estimate should be reported but treated as likely biased downward by pre-existing trends.

## Final conclusion (for the write-up)

Maryland's 2024 $15 minimum wage raised restaurant wages in border counties by roughly 2–5% relative to neighboring Pennsylvania counties. There is no statistically significant effect on restaurant employment, and the one model that hints at job losses also "finds" job losses in finance, where the policy shouldn't matter. With 16 counties, a small negative effect can't be ruled out.

## Resume bullet (real numbers)

> **Maryland Minimum Wage Impact Study** | R, fixest, ggplot2, BLS QCEW
> - Estimated the effect of Maryland's 2024 $15 minimum wage on restaurant wages and employment using a difference-in-differences design on 352 county-quarters across 16 MD–PA border counties, following Card & Krueger (1994)
> - Found a 2–5% wage increase and no statistically significant employment effect; validated results with an event study and a permutation test across all 12,870 possible county assignments
> - Identified a pre-trend bias through a placebo test on finance employment and adopted county-specific trends as the main specification

## Folder layout

```
md-minimum-wage/
├── PLAN.md
├── R/           # analysis scripts, run in order
├── data/raw/    # files exactly as downloaded from BLS (not edited)
├── data/clean/  # the cleaned dataset the analysis uses
└── output/      # charts and tables
```
