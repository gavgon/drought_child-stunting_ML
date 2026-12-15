# -----------------------------------------------------------------------------
# 0. Packages
# -----------------------------------------------------------------------------
library(tidyverse)

# -----------------------------------------------------------------------------
# 1. Load data
# -----------------------------------------------------------------------------
clusters <- read_rds("data/analysis/clusters.rds") |>
  filter(!is.na(share_stunted))

# -----------------------------------------------------------------------------
# 2. average stunting share for each country and each region
# -----------------------------------------------------------------------------
country_avg <- clusters |>
  group_by(cc) |>
  summarise(country_mean = mean(share_stunted))

region_avg <- clusters |>
  group_by(cc, region_id) |>
  summarise(region_mean = mean(share_stunted),
            region_rate = weighted.mean(share_stunted, n_kids)) # weighted by number of kids

# -----------------------------------------------------------------------------
# 3. attach the country and region averages to every cluster
# -----------------------------------------------------------------------------
d <- clusters |>
  left_join(country_avg, by = "cc") |>
  left_join(region_avg, by = c("cc", "region_id")) |>
  mutate(overall_mean = mean(share_stunted))

# -----------------------------------------------------------------------------
# 4. how far each cluster is from each level, squared
# -----------------------------------------------------------------------------
d <- d |>
  mutate(
    total_gap   = (share_stunted - overall_mean)^2,  # cluster vs. overall
    country_gap = (country_mean  - overall_mean)^2,  # country vs. overall
    region_gap  = (region_mean   - country_mean)^2,  # region vs. its country
    within_gap  = (share_stunted - region_mean)^2,   # cluster vs. its region
    noise       = region_rate * (1 - region_rate) / n_kids  # expected from chance alone
  )

# -----------------------------------------------------------------------------
# 5. average the gaps to get the variance at each level
# -----------------------------------------------------------------------------
variance <- d |>
  summarise(
    total   = mean(total_gap),
    country = mean(country_gap),
    region  = mean(region_gap),
    within  = mean(within_gap),
    noise   = mean(noise)
  )

# -----------------------------------------------------------------------------
# 6. turn into percentages for the table
# -----------------------------------------------------------------------------
variance |>
  mutate(
    country_observed = round(country / total * 100),
    region_observed  = round(region  / total * 100),
    within_observed  = round(within  / total * 100),
    country_no_noise = round(country / (total - noise) * 100),
    region_no_noise  = round(region  / (total - noise) * 100),
    within_no_noise  = round((within - noise) / (total - noise) * 100),
    noise_share      = round(noise / total * 100)   # the "about 85%"
  ) |>
  print(Inf)
