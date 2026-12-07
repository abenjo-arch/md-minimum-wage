# Step 1: Download BLS QCEW data for restaurants (NAICS 722) and keep
# the Maryland and Pennsylvania border counties.
#
# Run from the project folder:  Rscript R/01_download_data.R
# Another industry (e.g. finance, NAICS 52):  Rscript R/01_download_data.R 52
#
# Uses only base R, so nothing needs installing for this step.

# ---- Settings ---------------------------------------------------------------

args     <- commandArgs(trailingOnly = TRUE)
industry <- if (length(args) > 0) args[1] else "722"  # 722 = food services and drinking places
years    <- 2021:2026
last_qtr <- c(year = 2026, qtr = 2) # latest quarter BLS has published

# Maryland counties bordering Pennsylvania (treatment group)
md_counties <- c(
  "24023" = "Garrett",   "24001" = "Allegany", "24043" = "Washington",
  "24021" = "Frederick", "24013" = "Carroll",  "24005" = "Baltimore County",
  "24025" = "Harford",   "24015" = "Cecil"
)

# Pennsylvania counties bordering Maryland (comparison group)
pa_counties <- c(
  "42051" = "Fayette",  "42111" = "Somerset", "42009" = "Bedford",
  "42057" = "Fulton",   "42055" = "Franklin", "42001" = "Adams",
  "42133" = "York",     "42071" = "Lancaster", "42029" = "Chester"
)

counties <- c(md_counties, pa_counties)

dir.create("data/raw",   recursive = TRUE, showWarnings = FALSE)
dir.create("data/clean", recursive = TRUE, showWarnings = FALSE)

# ---- Download one file per quarter -----------------------------------------
# Each file covers every US county for this industry. Files already
# downloaded are skipped, so re-running the script is quick.

all_quarters <- list()

for (yr in years) {
  for (q in 1:4) {
    if (yr > last_qtr["year"] || (yr == last_qtr["year"] && q > last_qtr["qtr"])) next

    url  <- sprintf("https://data.bls.gov/cew/data/api/%d/%d/industry/%s.csv", yr, q, industry)
    file <- sprintf("data/raw/qcew_%s_%d_q%d.csv", industry, yr, q)

    if (!file.exists(file)) {
      message("Downloading ", yr, " Q", q, " ...")
      download.file(url, file, quiet = TRUE,
                    headers = c("User-Agent" = "Mozilla/5.0 (student research project)"))
      Sys.sleep(1)  # be polite to the BLS server
    }

    # Read FIPS and industry codes as text so leading zeros are kept
    df <- read.csv(file, colClasses = c(area_fips = "character", industry_code = "character"))

    # Keep only our 17 counties, private sector (own_code 5)
    df <- df[df$area_fips %in% names(counties) & df$own_code == 5, ]
    all_quarters[[length(all_quarters) + 1]] <- df
  }
}

raw <- do.call(rbind, all_quarters)

# ---- Build the clean dataset ----------------------------------------------

clean <- data.frame(
  fips          = raw$area_fips,
  county        = unname(counties[raw$area_fips]),
  state         = ifelse(substr(raw$area_fips, 1, 2) == "24", "MD", "PA"),
  year          = raw$year,
  qtr           = raw$qtr,
  # Employment is reported for each month; use the quarter's average
  employment    = (raw$month1_emplvl + raw$month2_emplvl + raw$month3_emplvl) / 3,
  avg_wkly_wage = raw$avg_wkly_wage,
  establishments = raw$qtrly_estabs,
  # "N" means BLS suppressed the numbers to protect business privacy
  suppressed    = raw$disclosure_code == "N"
)

clean$treated <- as.integer(clean$state == "MD")
clean$post    <- as.integer(clean$year >= 2024)   # $15 took effect Jan 1, 2024
clean$time    <- clean$year + (clean$qtr - 1) / 4 # handy for plotting

clean <- clean[order(clean$state, clean$county, clean$year, clean$qtr), ]
out_file <- sprintf("data/clean/qcew_%s_border.csv", industry)
write.csv(clean, out_file, row.names = FALSE)

# ---- Quick summary ---------------------------------------------------------

cat("\nSaved", out_file, "\n")
cat("Rows (county-quarters):", nrow(clean), "\n")
cat("Counties:", length(unique(clean$fips)), "of", length(counties), "\n")
cat("Quarters:", length(unique(clean$time)), "\n")
cat("Suppressed rows:", sum(clean$suppressed), "\n\n")

cat("Average employment per county (industry", industry, "), before vs. after 2024:\n")
print(aggregate(employment ~ state + post, data = clean[!clean$suppressed, ], FUN = mean))
