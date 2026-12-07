# Step 3: Difference-in-differences regressions and event study.
#
# Run from the project folder:  Rscript R/03_did.R
# Needs: fixest, ggplot2
#
# Main model:
#   log(outcome) ~ treated x post | county + quarter
#
#   treated x post = 1 for Maryland counties from 2024 Q1 on. Its coefficient
#   is the difference-in-differences estimate: how much MD changed after the
#   policy, beyond how much PA changed.
#   County fixed effects:  each county gets its own baseline level.
#   Quarter fixed effects: each quarter gets its own shock shared by all
#                          counties (seasons, the economy, inflation).
#   Standard errors are clustered by county, because the 22 quarters of one
#   county are not independent observations.

library(fixest)
library(ggplot2)

d <- read.csv("data/clean/qcew_722_border.csv", colClasses = c(fips = "character"))
d <- d[d$county != "Fulton", ]     # suppressed from 2025 on

d$log_emp     <- log(d$employment)
d$log_wage    <- log(d$avg_wkly_wage)
d$md_post     <- d$treated * d$post
d$quarter     <- factor(d$time)                      # one dummy per quarter
d$t           <- (d$time - 2024) * 4                 # quarters since 2024 Q1
d$event_time  <- round(d$t)                          # -12 ... +9

dir.create("output", showWarnings = FALSE)

# Turn a log coefficient into a % change: 100 x (e^b - 1)
pct <- function(b) 100 * (exp(b) - 1)

# ---- 1. Main difference-in-differences ------------------------------------

m_wage <- feols(log_wage ~ md_post | county + quarter, data = d, cluster = ~county)
m_emp  <- feols(log_emp  ~ md_post | county + quarter, data = d, cluster = ~county)

# Robustness: let every county have its own straight-line trend over time.
# This soaks up the pre-2024 drift we saw in step 2, so the estimate only
# counts changes that break from each county's existing path.
m_wage_tr <- feols(log_wage ~ md_post | county[t] + quarter, data = d, cluster = ~county)
m_emp_tr  <- feols(log_emp  ~ md_post | county[t] + quarter, data = d, cluster = ~county)

# Robustness: start in 2022 to leave out the 2021 COVID recovery.
d22 <- d[d$year >= 2022, ]
m_emp_22 <- feols(log_emp ~ md_post | county + quarter, data = d22, cluster = ~county)

models <- list(
  "Wages"                 = m_wage,
  "Wages + county trends" = m_wage_tr,
  "Employment"            = m_emp,
  "Employment + county trends" = m_emp_tr,
  "Employment, 2022 on"   = m_emp_22
)

# Save a standard regression table (the kind you'd put in a paper)
sink("output/did_results.txt")
cat("Difference-in-differences: Maryland vs. Pennsylvania border counties\n")
cat("Restaurants (NAICS 722). Outcome in logs. SEs clustered by county (16 clusters).\n\n")
print(etable(models, digits = 4, fitstat = ~ n + r2))
sink()
cat("Saved output/did_results.txt\n\n")

# Plain-English summary
summary_table <- do.call(rbind, lapply(names(models), function(name) {
  m  <- models[[name]]
  b  <- coef(m)["md_post"]
  se <- se(m)["md_post"]
  data.frame(
    model      = name,
    effect_pct = round(pct(b), 2),
    ci_low     = round(pct(b - 1.96 * se), 2),
    ci_high    = round(pct(b + 1.96 * se), 2),
    p_value    = round(pvalue(m)["md_post"], 3)
  )
}))
cat("Effect of the 2024 $15 minimum wage on Maryland border counties (%):\n")
print(summary_table, row.names = FALSE)
write.csv(summary_table, "output/did_summary.csv", row.names = FALSE)

# ---- 2. Event study --------------------------------------------------------
# Instead of one "after" estimate, estimate the MD - PA gap separately for
# every quarter, relative to the 2023 average (event_times -4 to -1 set to
# zero). Using a whole year as the baseline is steadier than a single quarter.
# Before 2024 the estimates should hover around 0 (parallel trends).
# After 2024 they show how the effect builds up over time.

es_wage <- feols(log_wage ~ i(event_time, treated, ref = -4:-1) | county + quarter,
                 data = d, cluster = ~county)
es_emp  <- feols(log_emp  ~ i(event_time, treated, ref = -4:-1) | county + quarter,
                 data = d, cluster = ~county)

event_points <- function(m) {
  ct <- as.data.frame(coeftable(m))
  out <- data.frame(
    event_time = as.numeric(sub(".*::(-?[0-9]+):.*", "\\1", rownames(ct))),
    est = pct(ct[, 1]),
    lo  = pct(ct[, 1] - 1.96 * ct[, 2]),
    hi  = pct(ct[, 1] + 1.96 * ct[, 2])
  )
  rbind(out, data.frame(event_time = -4:-1, est = 0, lo = 0, hi = 0))  # 2023 baseline
}

theme_study <- theme_minimal(base_size = 12) +
  theme(
    plot.title       = element_text(face = "bold", color = "#191919"),
    plot.subtitle    = element_text(color = "#666666"),
    plot.caption     = element_text(color = "#666666", hjust = 0, size = 9),
    axis.text        = element_text(color = "#666666"),
    axis.title       = element_text(color = "#666666"),
    panel.grid.major = element_line(color = "#e7e7e7", linewidth = 0.3),
    panel.grid.minor = element_blank(),
    plot.background  = element_rect(fill = "white", color = NA)
  )

event_chart <- function(m, title, file) {
  p <- event_points(m)
  g <- ggplot(p, aes(event_time, est)) +
    geom_hline(yintercept = 0, color = "#c2c2c2", linewidth = 0.4) +
    geom_vline(xintercept = -0.5, linetype = "dashed", color = "#666666", linewidth = 0.4) +
    annotate("text", x = -0.3, y = Inf, label = "$15 minimum wage", hjust = 0,
             vjust = 1.5, size = 3.3, color = "#666666") +
    geom_ribbon(aes(ymin = lo, ymax = hi), fill = "#257de0", alpha = 0.15) +
    geom_line(color = "#257de0", linewidth = 0.8) +
    geom_point(color = "#257de0", size = 1.8) +
    scale_x_continuous(breaks = seq(-12, 8, 4),
                       labels = function(x) ifelse(x == 0, "2024 Q1", sprintf("%+d", x))) +
    labs(title = title,
         subtitle = "Maryland minus Pennsylvania, % vs. 2023 average, with 95% confidence band",
         x = "Quarters relative to the policy", y = "Effect (%)",
         caption = "County and quarter fixed effects; SEs clustered by county (16 counties). Source: BLS QCEW, NAICS 722.") +
    theme_study
  ggsave(file.path("output", file), g, width = 9, height = 5.2, dpi = 200)
  cat("Saved output/", file, "\n", sep = "")
}

cat("\n")
event_chart(es_wage, "Event study: restaurant wages",      "5_event_study_wages.png")
event_chart(es_emp,  "Event study: restaurant employment", "6_event_study_employment.png")

# Joint test: are all the 2021-2022 estimates zero together? (parallel trends)
pre_names <- grep("::-([5-9]|1[0-2]):", names(coef(es_emp)), value = TRUE)
cat("\nParallel-trends test (all 2021-2022 quarters = 0), p-value:\n")
cat("  Wages:     ", round(wald(es_wage, keep = paste0("^(", paste(gsub("([:()])", "\\\\\\1", pre_names), collapse = "|"), ")$"), print = FALSE)$p, 3), "\n")
cat("  Employment:", round(wald(es_emp,  keep = paste0("^(", paste(gsub("([:()])", "\\\\\\1", pre_names), collapse = "|"), ")$"), print = FALSE)$p, 3), "\n")
cat("  (A small p-value, below 0.05, means the states were NOT moving together before 2024.)\n")
