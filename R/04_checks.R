# Step 4: Robustness checks.
#
# Run from the project folder:  Rscript R/04_checks.R
# Needs: fixest, ggplot2
#
# A. Permutation test (small-sample check)
#    With only 16 counties, the usual clustered standard errors can be too
#    optimistic. So instead: pretend a DIFFERENT set of 8 counties were
#    "Maryland", compute a fake effect, and repeat for every possible choice
#    of 8 out of 16 (12,870 of them). If the real effect is unusual compared
#    with the fakes, it's probably not just noise.
#
# B. Placebo industry
#    Run the same regression on an industry where almost nobody earns the
#    minimum wage (finance & insurance, NAICS 52). The policy shouldn't
#    affect it. If it shows a big "effect" too, something other than the
#    minimum wage is driving the restaurant results.
#    Needs the finance data first:  Rscript R/01_download_data.R 52

library(fixest)
library(ggplot2)

dir.create("output", showWarnings = FALSE)
pct <- function(b) 100 * (exp(b) - 1)

load_border <- function(industry) {
  d <- read.csv(sprintf("data/clean/qcew_%s_border.csv", industry),
                colClasses = c(fips = "character"))
  # Drop any county with suppressed (hidden) numbers in any quarter
  hidden <- unique(d$county[d$suppressed | d$employment == 0])
  if (length(hidden) > 0) cat("Industry", industry, "- dropping (suppressed):",
                              paste(hidden, collapse = ", "), "\n")
  d <- d[!d$county %in% hidden, ]
  d$log_emp  <- log(d$employment)
  d$log_wage <- log(d$avg_wkly_wage)
  d$md_post  <- d$treated * d$post
  d$quarter  <- factor(d$time)
  d$t        <- (d$time - 2024) * 4
  d
}

# ============================================================================
# A. Permutation test
# ============================================================================

d <- load_border("722")

# Shortcut: with every county observed in every quarter (a "balanced panel"),
# the regression from step 3 gives exactly the same answer as this simple
# calculation:
#   1. For each county: average after 2024 minus average before 2024
#   2. Effect = average of that change for "MD" counties minus for "PA" counties
# That makes 12,870 fake effects quick to compute.

county_change <- function(d, y) {
  after  <- tapply(d[[y]][d$post == 1], d$county[d$post == 1], mean)
  before <- tapply(d[[y]][d$post == 0], d$county[d$post == 0], mean)
  after - before
}

counties  <- sort(unique(d$county))
is_md     <- tapply(d$treated, d$county, max)[counties] == 1
all_draws <- combn(length(counties), sum(is_md))   # every way to pick 8 of 16

perm_test <- function(y, label) {
  change <- county_change(d, y)[counties]
  real   <- mean(change[is_md]) - mean(change[!is_md])

  # Check the shortcut matches the step 3 regression
  reg <- coef(feols(as.formula(paste(y, "~ md_post | county + quarter")), data = d))["md_post"]
  stopifnot(abs(reg - real) < 1e-8)

  fake <- apply(all_draws, 2, function(idx) mean(change[idx]) - mean(change[-idx]))
  p    <- mean(abs(fake) >= abs(real) - 1e-12)

  cat(sprintf("%-11s real effect %+.2f%%   permutation p-value %.3f   (fake effects as big: %d of %d)\n",
              label, pct(real), p, sum(abs(fake) >= abs(real) - 1e-12), length(fake)))
  data.frame(outcome = label, fake = pct(fake), real = pct(real), p = p)
}

cat("A. Permutation test (all", ncol(all_draws), "ways to choose 8 of 16 counties)\n")
perm <- rbind(perm_test("log_wage", "Wages"), perm_test("log_emp", "Employment"))

# Chart: where the real effect falls among the fakes
labels <- unique(perm[, c("outcome", "real", "p")])
labels$text <- sprintf("Real effect: %+.1f%%\np = %.3f", labels$real, labels$p)
labels$hjust <- ifelse(labels$real > 0, 1.08, -0.08)   # keep the label inside the panel
perm$outcome   <- factor(perm$outcome,   levels = c("Wages", "Employment"))
labels$outcome <- factor(labels$outcome, levels = c("Wages", "Employment"))

g <- ggplot(perm, aes(fake)) +
  geom_histogram(bins = 50, fill = "#257de0", color = "white", linewidth = 0.2) +
  geom_vline(data = labels, aes(xintercept = real), color = "#191919", linewidth = 0.7) +
  geom_text(data = labels, aes(x = real, y = Inf, label = text, hjust = hjust), vjust = 1.4,
            size = 3.3, color = "#191919", lineheight = 0.95) +
  facet_wrap(~ outcome, scales = "free") +
  labs(title = "Permutation test: is the real effect unusual?",
       subtitle = "Blue bars: 'effects' from all 12,870 fake ways of choosing 8 of the 16 counties as Maryland",
       x = "Effect (%)", y = "Number of fake assignments",
       caption = "Restaurants (NAICS 722), 2021 Q1 – 2026 Q2. p = share of fake effects at least as large (in either direction) as the real one.") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", color = "#191919"),
        plot.subtitle = element_text(color = "#666666"),
        plot.caption = element_text(color = "#666666", hjust = 0, size = 9),
        axis.text = element_text(color = "#666666"), axis.title = element_text(color = "#666666"),
        strip.text = element_text(face = "bold", color = "#191919", hjust = 0, size = 12),
        panel.grid.major = element_line(color = "#e7e7e7", linewidth = 0.3),
        panel.grid.minor = element_blank(),
        plot.background = element_rect(fill = "white", color = NA))
ggsave("output/7_permutation_test.png", g, width = 10, height = 5, dpi = 200)
cat("Saved output/7_permutation_test.png\n")

# ============================================================================
# B. Placebo industry: finance & insurance (NAICS 52)
# ============================================================================

cat("\nB. Placebo industry: finance & insurance (NAICS 52)\n")
if (!file.exists("data/clean/qcew_52_border.csv")) {
  cat("   No finance data yet. Run:  Rscript R/01_download_data.R 52\n")
} else {
  f <- load_border("52")
  f <- f[f$county %in% counties, ]   # same 16 counties as the restaurant analysis
  cat("   Counties used:", length(unique(f$county)), "\n")
  placebo <- list(
    "Finance wages"                      = feols(log_wage ~ md_post | county + quarter,    data = f, cluster = ~county),
    "Finance wages + county trends"      = feols(log_wage ~ md_post | county[t] + quarter, data = f, cluster = ~county),
    "Finance employment"                 = feols(log_emp  ~ md_post | county + quarter,    data = f, cluster = ~county),
    "Finance employment + county trends" = feols(log_emp  ~ md_post | county[t] + quarter, data = f, cluster = ~county)
  )
  out <- do.call(rbind, lapply(names(placebo), function(n) {
    m <- placebo[[n]]; b <- coef(m)["md_post"]; s <- se(m)["md_post"]
    data.frame(model = n, effect_pct = round(pct(b), 2),
               ci_low = round(pct(b - 1.96 * s), 2), ci_high = round(pct(b + 1.96 * s), 2),
               p_value = round(pvalue(m)["md_post"], 3))
  }))
  print(out, row.names = FALSE)
  write.csv(out, "output/placebo_summary.csv", row.names = FALSE)
  cat("   (Effects near 0 with large p-values are what we hope to see.)\n")
}
