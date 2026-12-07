# Did Maryland's $15 Minimum Wage Cost Restaurant Jobs?

### Evidence from the Maryland–Pennsylvania Border

*Alistair Benjo · December 2026 · Code and data: [github.com/abenjo-arch/md-minimum-wage](https://github.com/abenjo-arch/md-minimum-wage)*

---

## Summary

On January 1, 2024, Maryland raised its minimum wage from $13.25 to $15.00 an hour. Pennsylvania, its northern neighbor, stayed at the federal minimum of $7.25. I use this difference to estimate the policy's effect on restaurant workers, comparing 8 Maryland counties on the Pennsylvania border with 8 Pennsylvania counties on the Maryland border, using public employment records from 2021 to mid-2026.

**Findings:**

- **Wages rose.** Average weekly restaurant wages in Maryland border counties increased by about **2–5%** relative to Pennsylvania. The effect appears right after the policy and persists.
- **No detectable effect on jobs.** Restaurant employment shows no statistically significant change. My preferred estimate is **+1.1%** (95% CI: −2.1% to +4.5%).
- **One model suggests job losses, but it fails a placebo test.** A basic model estimates −2.7% (not significant). The same model also "finds" an 11.7% job loss in finance and insurance, an industry the minimum wage barely touches. That points to pre-existing trends in Maryland counties, not the policy.

With only 16 counties, a small negative employment effect cannot be ruled out.

---

## 1. Background

### The policy

Maryland's minimum wage rose every year in the period studied: $11.75 in 2021, $12.50 in 2022, $13.25 in 2023, and $15.00 from January 2024 under the Fair Wage Act of 2023. The 2024 increase ($1.75, or 13%) was the largest single step. Maryland's minimum cash wage for tipped workers stayed at $3.63, so many servers and bartenders were not directly affected.

Pennsylvania's minimum wage has been $7.25 since 2009. In practice, restaurant pay in Pennsylvania is well above that, so the real gap between the two states is smaller than $15 versus $7.25.

### Why the border

Comparing all of Maryland with all of Pennsylvania would mix the policy with many other differences: Philadelphia, Pittsburgh and the Washington, D.C. suburbs have very different economies. Counties on either side of the border share more: similar labor markets, weather and customers. This follows Card and Krueger (1994), who compared fast-food restaurants in New Jersey and Pennsylvania after New Jersey raised its minimum wage, and Dube, Lester and Reich (2010), who compared neighboring counties across state lines nationwide.

---

## 2. Data

**Source:** U.S. Bureau of Labor Statistics, Quarterly Census of Employment and Wages (QCEW). The QCEW counts nearly every job covered by unemployment insurance, reported by employers each quarter.

| | |
|---|---|
| **Industry** | Food services and drinking places (NAICS 722), private sector |
| **Period** | 2021 Q1 – 2026 Q2 (12 quarters before, 10 after) |
| **Maryland counties (8)** | Garrett, Allegany, Washington, Frederick, Carroll, Baltimore County, Harford, Cecil |
| **Pennsylvania counties (8)** | Fayette, Somerset, Bedford, Franklin, Adams, York, Lancaster, Chester |
| **Observations** | 352 county-quarters |
| **Outcomes** | Employment (average of the quarter's three months); average weekly wage |

Together these counties have about 59,000 restaurant jobs on the Maryland side and 57,000 on the Pennsylvania side.

Fulton County, PA was dropped: it has about 280 restaurant jobs, and BLS suppressed its data from 2025 onward to protect employer confidentiality.

---

## 3. Method

### Difference-in-differences

The core comparison is:

> **Effect** = (Maryland after − Maryland before) − (Pennsylvania after − Pennsylvania before)

Pennsylvania shows what would likely have happened in Maryland without the policy. Anything that hit both states, such as inflation, the post-COVID recovery or seasonal swings, cancels out.

In regression form:

```
log(outcome) = β · (Maryland × after 2024) + county effects + quarter effects + error
```

- **County effects** give each county its own baseline, so large Baltimore County and small Garrett County are compared fairly.
- **Quarter effects** absorb anything that affected all 16 counties in a given quarter.
- **β** is the estimated effect, in log points (converted to percent in the tables).
- Standard errors are clustered by county.

### Checks

1. **Event study.** Estimate the Maryland–Pennsylvania gap separately for each quarter, relative to the 2023 average. Before 2024 it should be near zero; after 2024 it shows how the effect develops.
2. **County-specific trends.** Allow each county its own straight-line trend, so the estimate counts only breaks from each county's existing path.
3. **Permutation test.** With only 16 counties, standard errors can be unreliable. I compute the "effect" for all 12,870 ways of labeling 8 of the 16 counties as Maryland and ask how unusual the real effect is.
4. **Placebo industry.** Run the same analysis on finance and insurance (NAICS 52), where very few workers earn the minimum wage. A credible model should find no effect there.

---

## 4. Results

### Wages rose

![Restaurant wages, Maryland vs. Pennsylvania](output/1_wages_by_state.png)

Apart from early 2021, Maryland and Pennsylvania restaurant wages mostly move together through 2023. From 2024 Maryland pulls ahead and stays ahead.

![Event study: wages](output/5_event_study_wages.png)

The event study shows the same thing: the gap jumps to about +3% in the first quarter of 2024 and stays between about +1% and +5% afterward. The pre-2024 estimates are noisy, especially 2021 during the COVID recovery, and a formal test rejects that they are jointly zero (p = 0.001). Allowing for county trends addresses this and gives a larger estimate.

### Employment: no detectable effect

![Event study: employment](output/6_event_study_employment.png)

Before 2024 the Maryland–Pennsylvania employment gap is flat, and a formal test finds no difference from zero (p = 0.73). After 2024 the estimate drifts down to about −3 to −5% by late 2025 and early 2026, but the 95% confidence band includes zero throughout.

### Main estimates

| Model | Wages | Employment |
|---|---|---|
| **Basic difference-in-differences** | **+2.3%** (p = 0.04) <br> CI +0.3 to +4.4 | −2.7% (p = 0.11) <br> CI −5.8 to +0.4 |
| **With county trends (preferred)** | **+5.1%** (p = 0.01) <br> CI +1.7 to +8.6 | +1.1% (p = 0.51) <br> CI −2.1 to +4.5 |
| **Excluding 2021** | | −2.2% (p = 0.18) <br> CI −5.3 to +0.9 |

*Restaurants (NAICS 722), 16 counties, 352 county-quarters. Effects in percent; 95% confidence intervals; standard errors clustered by county.*

### Robustness

**Permutation test.** Of the 12,870 possible fake assignments, only 582 produce a wage effect as large as the real one (p = 0.045), while 1,276 produce an employment effect as large (p = 0.099). These match the clustered p-values closely, so the small number of counties is not distorting the results.

![Permutation test](output/7_permutation_test.png)

**Placebo industry.** Finance and insurance should not respond to a minimum wage increase.

| Finance & insurance (placebo) | "Effect" | p |
|---|---|---|
| Wages, basic | −1.1% | 0.70 |
| Wages, county trends | −2.8% | 0.33 |
| **Employment, basic** | **−11.7%** | **0.007** |
| Employment, county trends | +1.0% | 0.81 |

The basic model fails: it finds a large, significant "job loss" in finance. The cause is a long decline in Maryland border-county finance employment that began well before 2024. Baltimore County alone went from about 21,800 finance jobs in 2021 to 18,300 in 2023 and 15,900 in 2026. With county trends, the placebo effect disappears.

This matters for the main result. If the basic model can mistake existing county trends for a policy effect in finance, it may do the same for restaurants. That is why I treat the county-trends model as the main specification.

### Putting the size in context

Maryland's minimum rose 13.2% in 2024. Under the preferred model, the employment confidence interval (−2.1% to +4.5%) rules out an employment elasticity more negative than about −0.16 with respect to the minimum wage. Under the basic model, the interval is −5.8% to +0.4%, which allows elasticities down to about −0.44. Much recent U.S. research finds small employment elasticities, often between about −0.2 and 0 (e.g., Dube, Lester and Reich, 2010; Cengiz et al., 2019), and the estimates here are consistent with that range.

---

## 5. Limitations

- **Small sample.** Sixteen counties give wide confidence intervals. The study can detect a wage increase but cannot rule out a modest job loss.
- **Choosing the model.** Whether to include county-specific trends is debated in the minimum wage literature (Neumark, Salas and Wascher, 2014). Trends can remove real policy effects if those effects build up gradually. I report both, and the placebo test is the main reason to prefer the trend model here.
- **Ongoing increases.** Maryland raised its minimum every year before 2024, so the "before" period is not policy-free. The estimate captures the additional effect of the larger 2024 step.
- **Tipped workers.** Maryland's tipped minimum did not change, so the policy mainly affected non-tipped staff such as cooks, dishwashers and counter workers.
- **Average wages, not hourly pay.** QCEW reports total pay per worker per week. It cannot separate a higher hourly rate from a change in hours.
- **Other differences.** Border counties are not identical. Baltimore County and Chester County are suburbs of large cities, while Garrett and Somerset are rural. Anything that changed in Maryland but not Pennsylvania in 2024–2026 would be mixed into the estimate.
- **Delayed effects.** The employment estimates turn negative about a year after the policy. If effects take longer to appear, later data could change the conclusion.

---

## 6. Conclusion

Maryland's 2024 increase to a $15 minimum wage raised restaurant wages in its Pennsylvania border counties by roughly 2–5% relative to neighboring Pennsylvania counties. I find no statistically significant effect on restaurant employment. The one model that suggests job losses also finds large job losses in finance, where the minimum wage should not matter, which points to pre-existing county trends rather than the policy. These results are consistent with much of the recent research finding small or undetectable employment effects of moderate minimum wage increases, though with only 16 counties a small negative effect remains possible.

---

## References

Card, D., & Krueger, A. B. (1994). Minimum wages and employment: A case study of the fast-food industry in New Jersey and Pennsylvania. *American Economic Review, 84*(4), 772–793.

Cengiz, D., Dube, A., Lindner, A., & Zipperer, B. (2019). The effect of minimum wages on low-wage jobs. *Quarterly Journal of Economics, 134*(3), 1405–1454.

Dube, A., Lester, T. W., & Reich, M. (2010). Minimum wage effects across state borders: Estimates using contiguous counties. *Review of Economics and Statistics, 92*(4), 945–964.

Neumark, D., Salas, J. M. I., & Wascher, W. (2014). Revisiting the minimum wage–employment debate: Throwing out the baby with the bathwater? *ILR Review, 67*(3_suppl), 608–648.

U.S. Bureau of Labor Statistics. *Quarterly Census of Employment and Wages*, 2021 Q1–2026 Q2. https://www.bls.gov/cew/

---

## Reproducing this analysis

All code is in R. From the project folder:

```bash
Rscript R/01_download_data.R        # restaurant data (NAICS 722)
Rscript R/01_download_data.R 52     # finance data for the placebo
Rscript R/02_explore.R              # charts 1–4
Rscript R/03_did.R                  # regressions and event studies
Rscript R/04_checks.R               # permutation test and placebo
```

Requires the R packages `fixest` and `ggplot2`.
