# Actuarial & Data Science Validation Metrics
# Includes weighted Gini index, decile lift, Poisson deviance, and SR 11-7 PSI drift.

#' Compute exposure-weighted normalized Gini index for insurance pricing models
#'
#' @param actual Numeric vector of observed losses (or pure premium * exposure)
#' @param predicted Numeric vector of predicted pure premiums
#' @param exposure Numeric vector of earned exposures (default = 1)
#' @return Numeric scalar normalized Gini coefficient in [-1, 1]
compute_weighted_gini <- function(actual, predicted, exposure = rep(1, length(actual))) {
  stopifnot(length(actual) == length(predicted), length(actual) == length(exposure))
  if (sum(actual) <= 0 || sum(exposure) <= 0) {
    return(NA_real_)
  }

  lorenz_gini <- function(y, score, w) {
    ord <- order(score, decreasing = FALSE)
    y_ord <- y[ord]
    w_ord <- w[ord]

    cum_w <- cumsum(w_ord) / sum(w_ord)
    cum_y <- cumsum(y_ord) / sum(y_ord)

    # Trapezoidal area under Lorenz curve
    cum_w_ext <- c(0, cum_w)
    cum_y_ext <- c(0, cum_y)
    auc <- sum(diff(cum_w_ext) * (head(cum_y_ext, -1) + tail(cum_y_ext, -1)) / 2)
    1 - 2 * auc
  }

  model_gini <- lorenz_gini(actual, predicted, exposure)
  perfect_gini <- lorenz_gini(actual, actual / pmax(exposure, 1e-6), exposure)

  if (abs(perfect_gini) < 1e-12) {
    return(NA_real_)
  }
  model_gini / perfect_gini
}

#' Compute mean Poisson deviance for claim frequency modeling
#'
#' @param actual Observed claim counts
#' @param predicted Predicted expected claim counts (must be > 0)
#' @return Numeric scalar mean Poisson deviance
compute_poisson_deviance <- function(actual, predicted) {
  pred_safe <- pmax(predicted, 1e-9)
  term <- ifelse(actual == 0, 0, actual * log(actual / pred_safe))
  2 * mean(term - (actual - pred_safe))
}

#' Compute Population Stability Index (PSI) for model monitoring (SR 11-7 governance)
#'
#' @param expected Numeric vector of baseline / training predictions
#' @param actual Numeric vector of monitoring / test predictions
#' @param bins Integer number of quantile bins (default = 10)
#' @return List with scalar `psi`, interpretation `status`, and bin breakdown `table`
compute_psi <- function(expected, actual, bins = 10L) {
  probs <- seq(0, 1, length.out = bins + 1L)
  breaks <- unique(stats::quantile(expected, probs = probs, na.rm = TRUE))
  breaks[1] <- -Inf
  breaks[length(breaks)] <- Inf

  exp_bins <- cut(expected, breaks = breaks, include.lowest = TRUE)
  act_bins <- cut(actual, breaks = breaks, include.lowest = TRUE)

  exp_pct <- as.numeric(table(exp_bins)) / length(expected)
  act_pct <- as.numeric(table(act_bins)) / length(actual)

  # Avoid log(0) with small floor
  eps <- 1e-6
  exp_pct <- pmax(exp_pct, eps)
  act_pct <- pmax(act_pct, eps)

  psi_contrib <- (act_pct - exp_pct) * log(act_pct / exp_pct)
  psi_total <- sum(psi_contrib)

  status <- if (psi_total < 0.10) {
    "Stable (< 0.10)"
  } else if (psi_total < 0.25) {
    "Moderate Shift (0.10 - 0.25)"
  } else {
    "Significant Drift (>= 0.25)"
  }

  list(
    psi = psi_total,
    status = status,
    table = tibble::tibble(
      bin = levels(exp_bins),
      expected_pct = exp_pct,
      actual_pct = act_pct,
      psi_contrib = psi_contrib
    )
  )
}

#' Build decile lift table comparing actual vs predicted pure premium
#'
#' @param df Data frame with `incurred_loss`, `earned_exposure`, and prediction column
#' @param pred_col Character name of predicted pure premium column
#' @param n_deciles Integer number of risk buckets (default = 10)
#' @return Tibble of decile-level actual/predicted pure premium and A/E ratio
compute_decile_lift <- function(df, pred_col = "pred_pure_premium_glm", n_deciles = 10L) {
  df |>
    dplyr::mutate(
      pred_val = .data[[pred_col]],
      decile = dplyr::ntile(pred_val, n_deciles)
    ) |>
    dplyr::group_by(decile) |>
    dplyr::summarise(
      policies = dplyr::n(),
      total_exposure = sum(earned_exposure),
      actual_pure_premium = sum(incurred_loss) / sum(earned_exposure),
      predicted_pure_premium = sum(pred_val * earned_exposure) / sum(earned_exposure),
      actual_to_expected = actual_pure_premium / pmax(predicted_pure_premium, 1e-6),
      .groups = "drop"
    )
}
