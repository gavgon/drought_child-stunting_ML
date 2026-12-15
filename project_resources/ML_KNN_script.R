# -----------------------------------------------------------------------------
# 0. Packages
# -----------------------------------------------------------------------------
library(tidyverse)
library(tidymodels)
library(vip)
library(parsnip)

# -----------------------------------------------------------------------------
# 1. Load & clean data
# Data is created from data_script_cluster.R
# -----------------------------------------------------------------------------
clusters <- read_rds("data/analysis/clusters.rds")
# Models cannot use a missing outcome, so drop clusters without a stunting share.
clusters <- clusters |>
  filter(!is.na(share_stunted))

# Grouped resampling requires the stratum to be the same for every row in a group. `share_stunted` varies by cluster, so first calculate each country's average and divide countries into four stunting-share groups.
country_strata <- clusters |>
  group_by(cc) |>
  summarise(country_stunting = mean(share_stunted, na.rm = TRUE), .groups = "drop") |>
  mutate(country_stratum = factor(ntile(country_stunting, 4)))

clusters <- clusters |>
  left_join(country_strata |> select(cc, country_stratum), by = "cc")

# -----------------------------------------------------------------------------
# 2. Make splits & recipe, grouping by country
# -----------------------------------------------------------------------------

set.seed(103)

split <- group_initial_split(
  clusters,
  group = cc,
  strata = country_stratum,
  prop = 0.75)  # hold out whole countries and stratify by country-level stunting share

cluster_train <- training(x = split)

cluster_test  <- testing(x = split)

cluster_rec <- recipe(share_stunted ~ 
          ALT_DEM +
          URBAN_RURA +
          spei_1000d +
          drought_share_1000d +
          spei_min_1000d +
          crop_ha_mean +
          staple_ha_mean +
          rainfed_ha +
          rainfed_share,
          data = cluster_train) |>
# KNN uses numeric predictors only; `URBAN_RURA` is encoded in the next step.
  step_impute_knn(all_numeric_predictors()) |>
  step_dummy(URBAN_RURA) |>
  step_normalize(all_predictors())

# -----------------------------------------------------------------------------
# 3. Set up CV
# -----------------------------------------------------------------------------

set.seed(103)

folds <- group_vfold_cv(cluster_train,
                        group = cc,
                        strata = country_stratum,
                        v = 5)

# -----------------------------------------------------------------------------
# 4. LASSO Model
# -----------------------------------------------------------------------------

lasso_grid <- grid_regular(penalty(), levels = 10)

lasso_mod <- linear_reg(
  penalty = tune(), 
  mixture = 1
) |>
  set_engine("glmnet")

lasso_wf <- workflow() |>
  add_recipe(cluster_rec) |>
  add_model(lasso_mod) 

lasso_cv <- lasso_wf |>
  tune_grid(
    resamples = folds,
    grid = lasso_grid
  )

lasso_best <- lasso_cv |>
  select_best(metric = "rmse")

lasso_final <- finalize_workflow(
  lasso_wf,
  parameters = lasso_best
)

lasso_coefs <- lasso_final |>
  fit(data = cluster_train) |>
  extract_fit_parsnip() |>
  vi(lambda = lasso_best$penalty) 


# -----------------------------------------------------------------------------
# 5. Linear Model
# -----------------------------------------------------------------------------

# create a linear regression model using the "lm" package as the engine
lm_mod <- linear_reg() |>
  set_engine("lm")

# create a workflow with the recipe and linear regression model you've created
lm_wf <- workflow() |>
  add_recipe(cluster_rec) |>
  add_model(lm_mod) 

# fit the model by piping your workflow
lm_cv <- lm_wf |>
  fit_resamples(resamples = folds)

# The ordinary linear model has no tuning parameters, so report its CV metrics
# directly instead of calling `select_best()` or `finalize_workflow()`.
collect_metrics(lm_cv)

# Fit on all training countries to extract variable importance. `last_fit()`
# below refits the workflow on the training split and evaluates held-out countries.
lm_fit <- lm_wf |>
  fit(data = cluster_train)

lm_coefs <- lm_fit |>
  extract_fit_parsnip() |>
  vi()


# -----------------------------------------------------------------------------
# 6. Final tests
# -----------------------------------------------------------------------------
# lasso on the held-out countries
lasso_test <- last_fit(lasso_final, split)
collect_metrics(lasso_test)

lasso_cv |>
  collect_metrics() |>
  filter(.metric == "rmse", penalty == lasso_best$penalty)

# lm on the held-out countries
lm_test <- last_fit(lm_wf, split)
collect_metrics(lm_test)

# baseline: predict the training average everywhere
rmse_vec(cluster_test$share_stunted,
         rep(mean(cluster_train$share_stunted), nrow(cluster_test)))



# -----------------------------------------------------------------------------
# 7. Region-level check
# -----------------------------------------------------------------------------
# Average the held-out predictions and observed shares up to DHS regions (v024), weighting clusters by number of children. Averaging cancels much of the sampling noise in small clusters.
baseline_value <- mean(cluster_train$share_stunted)

region_check <- augment(lasso_test) |>          # cluster_test + .pred
  group_by(cc, region_id) |>
  summarise(obs    = weighted.mean(share_stunted, n_kids),
            pred   = weighted.mean(.pred, n_kids),
            n_kids = sum(n_kids),
            .groups = "drop") |>
  mutate(baseline = baseline_value)

nrow(region_check)                                     # regions scored
count(region_check, cc)                                # regions per test country
rmse(region_check, truth = obs, estimate = pred)       # model
rmse(region_check, truth = obs, estimate = baseline)   # baseline
rsq(region_check,  truth = obs, estimate = pred)
