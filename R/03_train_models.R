# Frequency-Severity GLM & tidymodels XGBoost Modeling Pipeline
# Trains:
#   1. Poisson GLM (log link + log(earned_exposure) offset) for claim frequency
#   2. Gamma GLM (log link) for claim severity conditional on claim > 0
#   3. Combined Actuarial Pure Premium = E[Frequency] * E[Severity]
#   4. tidymodels XGBoost regressor benchmark for pure premium

#' Train frequency, severity, and pure premium models
#'
#' @param policy_data Tibble from `generate_auto_portfolio()`
#' @param out_dir Character output directory for saved models and coefficient tables
#' @param seed Integer random seed (default = 42)
#' @return List with fitted models, scored train/test datasets, and tidy relativities
train_claims_models <- function(policy_data, out_dir = "outputs", seed = 42L) {
  set.seed(seed)

  model_dir <- file.path(out_dir, "models")
  tbl_dir <- file.path(out_dir, "tables")
  dir.create(model_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

  # Feature engineering for actuarial non-linearities
  model_df <- policy_data |>
    dplyr::mutate(
      young_driver = as.integer(driver_age < 25),
      senior_driver = as.integer(driver_age > 70),
      prior_claims_capped = pmin(prior_claims_3yr, 4L),
      tenure_capped = pmin(tenure_years, 20),
      vehicle_value_k = vehicle_value / 1000
    )

  # Stratified 80/20 train/test split on claim indicator
  split_obj <- rsample::initial_split(model_df, prop = 0.80, strata = has_claim)
  train_df <- rsample::training(split_obj)
  test_df <- rsample::testing(split_obj)

  # 1. Frequency Model: Poisson GLM with log(earned_exposure) offset
  freq_glm <- stats::glm(
    claim_count ~ young_driver + senior_driver + territory + deductible +
      prior_claims_capped + telematics_score + tenure_capped + multi_policy_flag +
      offset(log(earned_exposure)),
    data = train_df,
    family = stats::poisson(link = "log")
  )

  # 2. Severity Model: Gamma GLM on positive-claim policies (weighted by claim_count)
  sev_train <- train_df |>
    dplyr::filter(claim_count > 0, incurred_loss > 0) |>
    dplyr::mutate(avg_claim_severity = incurred_loss / claim_count)

  sev_glm <- stats::glm(
    avg_claim_severity ~ vehicle_value_k + territory + coverage_tier +
      telematics_score + young_driver,
    data = sev_train,
    weights = claim_count,
    family = stats::Gamma(link = "log")
  )

  # Export interpretable actuarial rating relativities (exp(beta))
  freq_relativities <- broom::tidy(freq_glm) |>
    dplyr::mutate(
      model = "Frequency (Poisson GLM)",
      relativity = exp(estimate)
    )

  sev_relativities <- broom::tidy(sev_glm) |>
    dplyr::mutate(
      model = "Severity (Gamma GLM)",
      relativity = exp(estimate)
    )

  relativities_tbl <- dplyr::bind_rows(freq_relativities, sev_relativities)
  readr::write_csv(relativities_tbl, file.path(tbl_dir, "glm_rating_relativities.csv"))

  # 3. tidymodels XGBoost benchmark on annualized pure premium
  xgb_recipe <- recipes::recipe(
    pure_premium_actual ~ driver_age + tenure_years + vehicle_age + vehicle_value_k +
      territory + coverage_tier + deductible + prior_claims_capped +
      telematics_score + multi_policy_flag,
    data = train_df
  ) |>
    recipes::step_dummy(recipes::all_nominal_predictors())

  xgb_spec <- parsnip::boost_tree(
    trees = 250,
    tree_depth = 4,
    learn_rate = 0.04,
    min_n = 25,
    loss_reduction = 0.5
  ) |>
    parsnip::set_engine("xgboost") |>
    parsnip::set_mode("regression")

  xgb_wf <- workflows::workflow() |>
    workflows::add_recipe(xgb_recipe) |>
    workflows::add_model(xgb_spec)

  xgb_fit <- parsnip::fit(xgb_wf, data = train_df)

  # Helper to score datasets with both GLM and XGBoost predictions
  score_dataset <- function(df) {
    df_unit_exp <- dplyr::mutate(df, earned_exposure = 1.0)
    pred_freq_annual <- as.numeric(stats::predict(freq_glm, newdata = df_unit_exp, type = "response"))
    pred_sev <- as.numeric(stats::predict(sev_glm, newdata = df, type = "response"))
    pred_pp_glm <- pred_freq_annual * pred_sev

    pred_pp_xgb <- stats::predict(xgb_fit, new_data = df)$.pred |>
      pmax(25)

    # Calibrate XGBoost mean pure premium to training balance for fair lift comparison
    df |>
      dplyr::mutate(
        pred_freq_annual = pred_freq_annual,
        pred_expected_claims = pred_freq_annual * earned_exposure,
        pred_severity = pred_sev,
        pred_pure_premium_glm = pred_pp_glm,
        pred_pure_premium_xgb = pred_pp_xgb,
        legacy_pure_premium = earned_premium / (1.28 * earned_exposure)
      )
  }

  train_scored <- score_dataset(train_df)
  test_scored <- score_dataset(test_df)

  # Save model artifacts for Shiny simulator & reproducibility
  saveRDS(
    list(freq_glm = freq_glm, sev_glm = sev_glm, xgb_fit = xgb_fit),
    file.path(model_dir, "claims_models.rds")
  )

  list(
    freq_glm = freq_glm,
    sev_glm = sev_glm,
    xgb_fit = xgb_fit,
    train_scored = train_scored,
    test_scored = test_scored,
    relativities = relativities_tbl
  )
}
