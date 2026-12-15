library(tidyverse)
library(tidymodels)
library(vip)
library(parsnip)

clusters <- read_rds("data/analysis/clusters.rds")

set.seed(103)

split <- group_initial_split(
  clusters,
  group = cc,
  strata = share_stunted,
  prop = 0.75)  # whole countries held out, stunting share kept even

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
  step_impute_knn(all_predictors()) |>
  step_dummy(URBAN_RURA) |>
  step_normalize(all_predictors())


set.seed(103)

folds <- group_vfold_cv(cluster_train,
                        group = cc,
                        strata = share_stunted,
                        v = 5)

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


###### LM ######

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

# select the best model based on the "rmse" metric
lm_best <- lm_cv |>
  select_best(metric = "rmse")

# use the finalize_workflow() function with your workflow and the best model 
# to update (or "finalize") your workflow by modifying the line below
lm_final <- finalize_workflow(
  lm_wf,
  parameters = lm_best
)

# fit to the training data and extract coefficients
lm_coefs <- lm_final |>
  fit(data = cluster_train) |>
  extract_fit_parsnip() |>
  vi(lambda = lasso_best$penalty)


### Final Tests
# lasso on the held-out countries
lasso_test <- last_fit(lasso_final, split)
collect_metrics(lasso_test)

# lm on the held-out countries
lm_test <- last_fit(lm_final, split)
collect_metrics(lm_test)

# baseline: predict the training average everywhere
rmse_vec(cluster_test$share_stunted,
         rep(mean(cluster_train$share_stunted), nrow(cluster_test)))





