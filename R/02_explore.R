# Step 2: Charts of Maryland vs. Pennsylvania border counties over time.
#
# Run from the project folder:  Rscript R/02_explore.R
# Needs: ggplot2  (install.packages("ggplot2"))
#
# The question these charts answer: did MD and PA move together BEFORE 2024
# (the "parallel trends" check), and did they split apart AFTER?

library(ggplot2)

d <- read.csv("data/clean/qcew_722_border.csv", colClasses = c(fips = "character"))

# Fulton County, PA is suppressed from 2025 on, so drop it entirely.
d <- d[d$county != "Fulton", ]

dir.create("output", showWarnings = FALSE)

# ---- Put every county on the same scale -----------------------------------
# Baltimore County has ~25,000 restaurant jobs, Bedford ~1,000. To compare
# them fairly, measure each county against ITSELF: the % difference from its
# own 2023 average. Logs make this a percentage change (x 100 ~ %).

pct_vs_2023 <- function(values, county, year) {
  base <- ave(ifelse(year == 2023, log(values), NA), county,
              FUN = function(x) mean(x, na.rm = TRUE))
  100 * (log(values) - base)
}

d$emp_pct  <- pct_vs_2023(d$employment,    d$county, d$year)
d$wage_pct <- pct_vs_2023(d$avg_wkly_wage, d$county, d$year)

# Average across counties within each state, for each quarter
by_state <- aggregate(cbind(emp_pct, wage_pct) ~ state + time, data = d, FUN = mean)

# The MD - PA gap each quarter. Seasons affect both states alike, so they
# mostly cancel out here.
md <- by_state[by_state$state == "MD", ]
pa <- by_state[by_state$state == "PA", ]
gap <- data.frame(time = md$time,
                  emp_gap  = md$emp_pct  - pa$emp_pct,
                  wage_gap = md$wage_pct - pa$wage_pct)

# ---- Chart style -----------------------------------------------------------

state_colors <- c(MD = "#257de0", PA = "#f47230")
state_labels <- c(MD = "Maryland (8 counties)", PA = "Pennsylvania (8 counties)")
policy_date  <- 2024  # $15 minimum wage took effect Jan 1, 2024

theme_study <- theme_minimal(base_size = 12) +
  theme(
    plot.title         = element_text(face = "bold", color = "#191919"),
    plot.subtitle      = element_text(color = "#666666"),
    plot.caption       = element_text(color = "#666666", hjust = 0, size = 9),
    axis.text          = element_text(color = "#666666"),
    axis.title         = element_text(color = "#666666"),
    panel.grid.major   = element_line(color = "#e7e7e7", linewidth = 0.3),
    panel.grid.minor   = element_blank(),
    legend.position    = "top",
    legend.justification = "left",
    legend.title       = element_blank(),
    legend.text        = element_text(color = "#666666"),
    plot.background    = element_rect(fill = "white", color = NA)
  )

policy_line <- list(
  geom_vline(xintercept = policy_date, linetype = "dashed", color = "#666666", linewidth = 0.4),
  annotate("text", x = policy_date + 0.05, y = Inf, label = "$15 minimum wage",
           hjust = 0, vjust = 1.5, size = 3.3, color = "#666666")
)

source_note <- "Source: BLS QCEW, NAICS 722 (food services & drinking places), private sector. Fulton County, PA excluded (suppressed data)."

# Direct labels at the right end of each line
last_points <- by_state[by_state$time == max(by_state$time), ]

state_chart <- function(y, title, subtitle, ylab) {
  ggplot(by_state, aes(time, .data[[y]], color = state)) +
    geom_hline(yintercept = 0, color = "#c2c2c2", linewidth = 0.4) +
    policy_line +
    geom_line(linewidth = 0.8) +
    geom_point(size = 1.6) +
    geom_text(data = last_points, aes(label = state), hjust = -0.4,
              size = 3.5, fontface = "bold", color = "#191919", show.legend = FALSE) +
    scale_color_manual(values = state_colors, labels = state_labels) +
    scale_x_continuous(breaks = 2021:2026, expand = expansion(mult = c(0.02, 0.06))) +
    labs(title = title, subtitle = subtitle, x = NULL, y = ylab, caption = source_note) +
    theme_study
}

gap_chart <- function(y, title, subtitle, ylab) {
  ggplot(gap, aes(time, .data[[y]])) +
    geom_hline(yintercept = 0, color = "#c2c2c2", linewidth = 0.4) +
    policy_line +
    geom_line(color = "#257de0", linewidth = 0.8) +
    geom_point(color = "#257de0", size = 1.6) +
    scale_x_continuous(breaks = 2021:2026) +
    labs(title = title, subtitle = subtitle, x = NULL, y = ylab, caption = source_note) +
    theme_study
}

# ---- Make and save the charts ---------------------------------------------

save <- function(plot, name) {
  ggsave(file.path("output", name), plot, width = 9, height = 5.2, dpi = 200)
  cat("Saved output/", name, "\n", sep = "")
}

save(state_chart("wage_pct",
                 "Restaurant wages: Maryland vs. Pennsylvania border counties",
                 "Average weekly wage, % difference from each county's 2023 average",
                 "% vs. 2023"),
     "1_wages_by_state.png")

save(state_chart("emp_pct",
                 "Restaurant employment: Maryland vs. Pennsylvania border counties",
                 "Employment, % difference from each county's 2023 average",
                 "% vs. 2023"),
     "2_employment_by_state.png")

save(gap_chart("wage_gap",
               "Wage gap: Maryland minus Pennsylvania",
               "Above 0 = MD wages grew more than PA's relative to 2023 (percentage points)",
               "MD − PA (pct. points)"),
     "3_wage_gap.png")

save(gap_chart("emp_gap",
               "Employment gap: Maryland minus Pennsylvania",
               "Below 0 = MD employment grew less than PA's relative to 2023 (percentage points)",
               "MD − PA (pct. points)"),
     "4_employment_gap.png")

# ---- Numbers behind the charts --------------------------------------------

gap$year <- floor(gap$time)
yearly <- aggregate(cbind(wage_gap, emp_gap) ~ year, data = gap, FUN = mean)
cat("\nAverage MD − PA gap by year (percentage points, relative to 2023):\n")
print(round(yearly, 2), row.names = FALSE)

# Were the states already drifting apart before 2024? (pre-trend slope)
pre <- gap[gap$time < policy_date, ]
cat("\nPre-2024 trend in the gap (pct. points per year):\n")
cat("  Wages:     ", round(coef(lm(wage_gap ~ time, data = pre))[2], 2), "\n")
cat("  Employment:", round(coef(lm(emp_gap  ~ time, data = pre))[2], 2), "\n")

write.csv(by_state, "output/state_by_quarter.csv", row.names = FALSE)
write.csv(gap,      "output/gap_by_quarter.csv",   row.names = FALSE)
