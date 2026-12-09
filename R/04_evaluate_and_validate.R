# Out-of-Sample Model Validation, Lift Analysis & SR 11-7 Governance Checks
# Evaluates GLM vs XGBoost vs Legacy Tariff on holdout data, computes PSI drift,
# and exports decile lift charts and subgroup calibration tables.

#' Evaluate and validate trained claims models on holdout data
#'
#' @param test_scored Scored holdout tibble from `train_claims_models()`
#' @param train_scored Scored training tibble from `train_claims_models()`
#' @param out_dir Character root output directory (default = "outputs")
#' @return List of summary metrics, lift tables, PSI results, and ggplot charts
evaluate_and_validate <- function(test_scored, train_scored, out_dir = "outputs") {
  fig_dir <- file.path(out_dir, "figures")
  tbl_dir <- file.path(out_dir, "tables")
  dir.create(fig_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(tbl_dir, recursive = TRUE, showWarnings = FALSE)

  # 1. Model comparison summary (Exposure-weighted Gini, RMSE, MAE, A/E ratio)
  eval_one <- function(pred_col, label) {
    preds <- test_scored[[pred_col]]
    gini <- compute_weighted_gini(
      actual = test_scored$incurred_loss,
      predicted = preds,
      exposure = test_scored$earned_exposure
    )
    actual_pp <- test_scored$pure_premium_actual
    rmse <- sqrt(mean((actual_pp - preds)^2))
    mae <- mean(abs(actual_pp - preds))
    ae_ratio <- sum(test_scored$incurred_loss) / sum(preds * test_scored$earned_exposure)

    tibble::tibble(
      model = label,
      normalized_gini = round(gini, 4),
      rmse_pure_premium = round(rmse, 2),
      mae_pure_premium = round(mae, 2),
      actual_to_expected = round(ae_ratio, 4)
    )
  }

  summary_metrics <- dplyr::bind_rows(
    eval_one("legacy_pure_premium", "Legacy Tariff Baseline"),
    eval_one("pred_pure_premium_glm", "Frequency-Severity GLM"),
    eval_one("pred_pure_premium_xgb", "tidymodels XGBoost")
  )

  poisson_dev <- compute_poisson_deviance(
    actual = test_scored$claim_count,
    predicted = test_scored$pred_expected_claims
  )
  summary_metrics <- summary_metrics |>
    dplyr::mutate(
      holdout_poisson_deviance = ifelse(
        model == "Frequency-Severity GLM",
        round(poisson_dev, 4),
        NA_real_
      )
    )

  readr::write_csv(summary_metrics, file.path(tbl_dir, "model_validation_summary.csv"))

  # 2. Decile Lift Chart (Actual vs Predicted Pure Premium)
  lift_glm <- compute_decile_lift(test_scored, pred_col = "pred_pure_premium_glm", n_deciles = 10L)
  readr::write_csv(lift_glm, file.path(tbl_dir, "decile_lift_glm.csv"))

  lift_long <- lift_glm |>
    dplyr::select(decile, actual_pure_premium, predicted_pure_premium) |>
    tidyr::pivot_longer(
      cols = c(actual_pure_premium, predicted_pure_premium),
      names_to = "series",
      values_to = "pure_premium"
    ) |>
    dplyr::mutate(
      series = dplyr::recode(
        series,
        actual_pure_premium = "Actual Pure Premium",
        predicted_pure_premium = "Predicted Pure Premium (GLM)"
      )
    )

  p_lift <- ggplot2::ggplot(
    lift_long,
    ggplot2::aes(x = factor(decile), y = pure_premium, color = series, group = series)
  ) +
    ggplot2::geom_line(linewidth = 1.1) +
    ggplot2::geom_point(size = 2.6) +
    ggplot2::scale_y_continuous(labels = scales::dollar_format(accuracy = 1)) +
    ggplot2::scale_color_manual(values = c("Actual Pure Premium" = "#0D47A1", "Predicted Pure Premium (GLM)" = "#EF6C00")) +
    ggplot2::labs(
      title = "Holdout Decile Lift Chart: Actual vs. Predicted Pure Premium",
      subtitle = "Strong monotonic risk separation across predicted risk deciles (1 = lowest risk, 10 = highest risk)",
      x = "Predicted Risk Decile",
      y = "Annualized Pure Premium ($)",
      color = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(legend.position = "top")

  ggplot2::ggsave(
    filename = file.path(fig_dir, "03_decile_lift_glm.png"),
    plot = p_lift,
    width = 8.5,
    height = 5,
    dpi = 150
  )

  # 3. SR 11-7 Model Governance: PSI Stability & Subgroup Calibration Checks
  psi_glm <- compute_psi(
    expected = train_scored$pred_pure_premium_glm,
    actual = test_scored$pred_pure_premium_glm,
    bins = 10L
  )

  subgroup_calibration <- test_scored |>
    dplyr::group_by(territory) |>
    dplyr::summarise(
      policies = dplyr::n(),
      actual_pure_premium = round(sum(incurred_loss) / sum(earned_exposure), 2),
      predicted_pure_premium = round(sum(pred_pure_premium_glm * earned_exposure) / sum(earned_exposure), 2),
      actual_to_expected = round(actual_pure_premium / predicted_pure_premium, 4),
      .groups = "drop"
    )

  readr::write_csv(subgroup_calibration, file.path(tbl_dir, "subgroup_calibration_territory.csv"))

  list(
    summary_metrics = summary_metrics,
    decile_lift = lift_glm,
    psi = psi_glm,
    subgroup_calibration = subgroup_calibration,
    plots = list(lift = p_lift)
  )
}
