# Synthetic Personal Auto Insurance Portfolio Generator
# Models realistic USAA-style personal auto risk drivers, exposure, claim frequency,
# and claim severity for reproducible actuarial & data science experimentation.

#' Generate a synthetic personal auto insurance dataset
#'
#' @param n_policies Integer number of policy terms to simulate (default = 25000)
#' @param seed Integer random seed for reproducibility (default = 42)
#' @return Tibble with policy attributes, exposure, claims, severity, and baseline premium
generate_auto_portfolio <- function(n_policies = 25000L, seed = 42L) {
  set.seed(seed)

  policy_id <- sprintf("POL-%06d", seq_len(n_policies))
  earned_exposure <- round(stats::runif(n_policies, min = 0.25, max = 1.0), 3)

  driver_age <- round(pmin(pmax(stats::rnorm(n_policies, mean = 42, sd = 14), 18), 85))
  tenure_years <- round(pmin(pmax(stats::rexp(n_policies, rate = 1 / 6), 0), pmax(driver_age - 18, 0)), 1)
  vehicle_age <- sample(0:18, size = n_policies, replace = TRUE, prob = dpois(0:18, lambda = 6))
  vehicle_value <- round(pmax(6000, 42000 * exp(-0.085 * vehicle_age) + stats::rnorm(n_policies, 0, 3500)), 0)

  territory <- factor(
    sample(c("Urban", "Suburban", "Rural"), n_policies, replace = TRUE, prob = c(0.32, 0.48, 0.20)),
    levels = c("Rural", "Suburban", "Urban")
  )

  coverage_tier <- factor(
    sample(c("Basic", "Standard", "Comprehensive"), n_policies, replace = TRUE, prob = c(0.22, 0.48, 0.30)),
    levels = c("Basic", "Standard", "Comprehensive")
  )

  deductible <- factor(
    sample(c(250, 500, 1000), n_policies, replace = TRUE, prob = c(0.20, 0.55, 0.25)),
    levels = c(250, 500, 1000)
  )

  prior_claims_3yr <- stats::rpois(n_policies, lambda = 0.28)
  telematics_score <- round(pmin(pmax(stats::rnorm(n_policies, mean = 76, sd = 13), 25), 100), 1)
  multi_policy_flag <- stats::rbinom(n_policies, size = 1, prob = 0.58)

  # True log-linear claim frequency model (annualized)
  age_young_risk <- ifelse(driver_age < 25, 0.58, ifelse(driver_age > 70, 0.22, 0.0))
  territory_freq <- dplyr::case_when(
    territory == "Urban" ~ 0.36,
    territory == "Suburban" ~ 0.14,
    TRUE ~ 0.0
  )
  deductible_freq <- dplyr::case_when(
    deductible == "250" ~ 0.14,
    deductible == "500" ~ 0.0,
    TRUE ~ -0.18
  )

  log_lambda <- -2.35 +
    age_young_risk +
    territory_freq +
    deductible_freq +
    0.34 * pmin(prior_claims_3yr, 4) -
    0.022 * (telematics_score - 75) -
    0.018 * pmin(tenure_years, 20) -
    0.12 * multi_policy_flag

  expected_claims <- earned_exposure * exp(log_lambda)
  claim_count <- stats::rpois(n_policies, lambda = expected_claims)

  # True log-linear claim severity model (conditional on claim_count > 0)
  territory_sev <- dplyr::case_when(
    territory == "Urban" ~ 0.18,
    territory == "Suburban" ~ 0.07,
    TRUE ~ 0.0
  )
  coverage_sev <- dplyr::case_when(
    coverage_tier == "Comprehensive" ~ 0.24,
    coverage_tier == "Standard" ~ 0.10,
    TRUE ~ 0.0
  )

  log_mu <- 7.55 +
    0.016 * (vehicle_value / 1000 - 22) +
    territory_sev +
    coverage_sev -
    0.008 * (telematics_score - 75) +
    0.09 * ifelse(driver_age < 25, 1, 0)

  mean_severity <- exp(log_mu)
  gamma_shape <- 2.2

  incurred_loss <- vapply(seq_len(n_policies), function(i) {
    if (claim_count[i] == 0L) {
      return(0.0)
    }
    sum(stats::rgamma(claim_count[i], shape = gamma_shape, scale = mean_severity[i] / gamma_shape))
  }, numeric(1))

  # Legacy tariff premium (simulates a simpler baseline rating table before ML/telematics uplift)
  legacy_pure_premium <- exp(
    5.45 +
      0.30 * ifelse(driver_age < 25, 1, 0) +
      0.18 * (territory == "Urban") +
      0.14 * (coverage_tier == "Comprehensive") +
      0.12 * pmin(prior_claims_3yr, 3)
  )
  earned_premium <- round(legacy_pure_premium * 1.28 * earned_exposure, 2)

  tibble::tibble(
    policy_id = policy_id,
    earned_exposure = earned_exposure,
    driver_age = driver_age,
    tenure_years = tenure_years,
    vehicle_age = vehicle_age,
    vehicle_value = vehicle_value,
    territory = territory,
    coverage_tier = coverage_tier,
    deductible = deductible,
    prior_claims_3yr = prior_claims_3yr,
    telematics_score = telematics_score,
    multi_policy_flag = factor(multi_policy_flag, levels = c(0, 1), labels = c("Single", "Multi")),
    claim_count = claim_count,
    incurred_loss = round(incurred_loss, 2),
    earned_premium = earned_premium,
    has_claim = factor(ifelse(claim_count > 0, "Yes", "No"), levels = c("No", "Yes")),
    pure_premium_actual = incurred_loss / earned_exposure
  )
}
