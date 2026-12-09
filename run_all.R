# Master reproducible pipeline runner
# Usage: Rscript run_all.R

message("=== Auto Insurance Claims Risk Modeling Pipeline ===")

source("R/utils_metrics.R")
source("R/01_generate_data.R")
source("R/02_eda_diagnostics.R")
source("R/03_train_models.R")
source("R/04_evaluate_and_validate.R")

message("1/4 Generating synthetic personal auto insurance portfolio...")
policy_data <- generate_auto_portfolio(n_policies = 25000, seed = 42)
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
saveRDS(policy_data, "data/raw/auto_policies.rds")

message("2/4 Running EDA diagnostics and generating portfolio charts...")
eda_results <- run_eda_diagnostics(policy_data, out_dir = "outputs")

message("3/4 Training frequency, severity, and pure premium models...")
model_results <- train_claims_models(policy_data, out_dir = "outputs")

message("4/4 Evaluating out-of-sample lift, Gini, calibration, and PSI drift...")
validation_results <- evaluate_and_validate(
  test_scored = model_results$test_scored,
  train_scored = model_results$train_scored,
  out_dir = "outputs"
)

message("=== Pipeline complete. Key validation metrics: ===")
print(validation_results$summary_metrics)
