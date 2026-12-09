library(testthat)

source("../../R/utils_metrics.R")
source("../../R/01_generate_data.R")

test_that("synthetic auto portfolio generates expected schema and valid ranges", {
  df <- generate_auto_portfolio(n_policies = 1000L, seed = 123L)

  expect_equal(nrow(df), 1000L)
  expect_true(all(df$earned_exposure > 0 & df$earned_exposure <= 1))
  expect_true(all(df$claim_count >= 0))
  expect_true(all(df$incurred_loss >= 0))
  expect_true(all(df$incurred_loss[df$claim_count == 0] == 0))
  expect_true(all(df$incurred_loss[df$claim_count > 0] > 0))
})

test_that("weighted Gini ranks perfect predictions at 1.0 and beats random noise", {
  set.seed(7)
  exposure <- runif(500, 0.5, 1.0)
  true_pp <- exp(rnorm(500, mean = 5.5, sd = 0.5))
  actual_loss <- true_pp * exposure

  perfect_gini <- compute_weighted_gini(actual_loss, true_pp, exposure)
  random_gini <- compute_weighted_gini(actual_loss, runif(500), exposure)

  expect_equal(round(perfect_gini, 6), 1.0)
  expect_true(abs(random_gini) < 0.2)
})

test_that("PSI detects stable vs drifted distributions accurately", {
  set.seed(99)
  baseline <- rnorm(2000, mean = 500, sd = 100)
  stable_new <- rnorm(2000, mean = 502, sd = 100)
  drifted_new <- rnorm(2000, mean = 650, sd = 120)

  psi_stable <- compute_psi(baseline, stable_new, bins = 10L)
  psi_drifted <- compute_psi(baseline, drifted_new, bins = 10L)

  expect_lt(psi_stable$psi, 0.10)
  expect_gt(psi_drifted$psi, 0.25)
})
