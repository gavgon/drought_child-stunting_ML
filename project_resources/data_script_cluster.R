# =============================================================================
# data_script_cluster.R
# Builds the cluster-level analysis file for the food-aid targeting model.
# Everything comes from kids_merged.rds, created by data_script_survey.R.
#
# One row = one DHS cluster (village / neighborhood) in one survey.
#   Outcome : share of children under 24 months who are stunted (weighted)
#   Drought : SPEI over the 33 months (first 1,000 days) that END 6 MONTHS
#             BEFORE the survey, so a planner could run the model 6 months
#             ahead of when stunting would be measured.
#   Crops   : MapSPAM 2020 harvested area, treated as a fixed feature of place.
#
# Input : data/analysis/kids_merged.rds  (made by data_script_survey.R)
#         data/spei01.nc                 (SPEIbase v2.11, monthly, 0.5 deg)
# Output: data/analysis/clusters.rds

# =============================================================================

# -----------------------------------------------------------------------------
# 0. Packages
# -----------------------------------------------------------------------------
library(tidyverse)
library(terra)

# -----------------------------------------------------------------------------
# 1. Window Settings
# -----------------------------------------------------------------------------
lead_months   <- 6    # gap between end of drought window and the survey
window_months <- 33   # first 1,000 days: ~9 months in utero + 24 months
max_age       <- 24   # children under this age (months) count toward outcome
drought_cut   <- -1   # SPEI below this = drought month (moderate or worse)

lags <- (lead_months + 1):(lead_months + window_months)

# -----------------------------------------------------------------------------
# 2. Read child-level file
# -----------------------------------------------------------------------------
kids_merged <- read_rds("data/analysis/kids_merged.rds")

# (v000 = country code + DHS phase, e.g. "KE7"; one per survey round.)
kids_merged |>
  distinct(cc, v000) |>
  count(cc) |>
  filter(n > 1)

# -----------------------------------------------------------------------------
# 3. One row per cluster: location and interview date
# -----------------------------------------------------------------------------
# Every child in a cluster shares the same GPS point, so we only need SPEI once per cluster. The median interview month stands in for the cluster's survey date (fieldwork in one cluster usually takes a few days).
cluster <- kids_merged |>
  group_by(cc, cluster_id) |>
  summarise(LATNUM  = first(LATNUM),
            LONGNUM = first(LONGNUM),
            int_cmc = round(median(v008)),   # CMC = months since Jan 1900
            .groups = "drop") |>
  filter(!(LATNUM == 0 & LONGNUM == 0))      # DHS codes missing GPS as 0,0

# -----------------------------------------------------------------------------
# 4. SPEI at each cluster, every month since 2005
# -----------------------------------------------------------------------------

spei <- rast("data/spei01.nc", subds = "spei")
spei <- spei[[time(spei) >= as.Date("2006-01-01")]] # Ensures all survey dates are included

# point = the cluster locations as a terra point layer (lon/lat, WGS84), so terra can look up which 0.5-degree SPEI cell each cluster falls in.
point <- vect(cluster, geom = c("LONGNUM", "LATNUM"), crs = "EPSG:4326")

vals <- terra::extract(spei, point, ID = FALSE)
names(vals) <- format(time(spei), "%Y-%m")

spei_long <- vals |>
  mutate(cluster_id = cluster$cluster_id) |>
  pivot_longer(-cluster_id, names_to = "ym", values_to = "spei") |>
  mutate(cmc = (as.integer(substr(ym, 1, 4)) - 1900) * 12 + # Creates CMC code to align dates with DHS
               as.integer(substr(ym, 6, 7))) |>
  select(cluster_id, cmc, spei)

# -----------------------------------------------------------------------------
# 5. Drought window: 33 months ending 6 months before the survey
# -----------------------------------------------------------------------------
drought <- spei_long |>
  inner_join(select(cluster, cluster_id, int_cmc), by = "cluster_id") |>
  mutate(lag = int_cmc - cmc) |>                 # months before interview
  filter(lag %in% lags) |>
  group_by(cluster_id) |>
  summarise(
    spei_1000d          = mean(spei, na.rm = TRUE),             # avg wetness
    drought_share_1000d = mean(spei < drought_cut, na.rm = TRUE), # share of dry months
    spei_min_1000d      = min(spei, na.rm = TRUE),              # worst month
    n_spei_months       = sum(!is.na(spei)),                    
    .groups = "drop") |>
  mutate(across(c(spei_1000d, drought_share_1000d, spei_min_1000d),
                ~ if_else(n_spei_months == 0, NA_real_, .x)))

# -----------------------------------------------------------------------------
# 6. Outcome + place features, one row per cluster
# -----------------------------------------------------------------------------
clusters <- kids_merged |>
  filter(age_months < max_age) |>
  group_by(cc, cluster_id) |>
  summarise(
    share_stunted = weighted.mean(stunted == "yes", wt),  # outcome, 0 to 1
    n_kids        = n(),                                   # children behind it
    across(c(v024, ALT_DEM, URBAN_RURA,
             crop_ha_mean, staple_ha_mean, rainfed_ha, rainfed_share), first),
    .groups = "drop") |>
  mutate(ALT_DEM    = na_if(ALT_DEM, 9999),     # DHS missing elevation code
         region_id  = paste(cc, v024, sep = "_"),  # region, unique across countries
         URBAN_RURA = factor(URBAN_RURA)) |>
  inner_join(drought, by = "cluster_id")
# --------------------------
# 7. Save
# -----------------------------------------------------------------------------
write_rds(clusters, "data/analysis/clusters.rds")
