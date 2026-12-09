# Personal Auto Insurance Claims Frequency, Severity & Pure Premium Modeling (R)

[![R-CI](https://github.com/radhavani19-ui/usaa-auto-claims-risk-modeling/actions/workflows/r-ci.yml/badge.svg)](https://github.com/radhavani19-ui/usaa-auto-claims-risk-modeling/actions/workflows/r-ci.yml)

An end-to-end, reproducible **R** data science project modeling personal auto insurance claim frequency, claim severity, and annualized pure premium. Built with `tidyverse`, `tidymodels`, `xgboost`, `shiny`, `rmarkdown`, and `testthat` to reflect production P&C insurance analytics and **SR 11-7** model risk management standards.

---

## Business Problem

In personal auto insurance, accurately pricing risk requires separating **how often** a member files a claim (*frequency*) from **how costly** each claim is (*severity*), while accounting for partial-year policy **exposure**. Legacy rating tables often omit behavioral signals (such as telematics safe-driving scores and multi-policy member tenure), leading to adverse selection and mispriced loss ratios.

This project demonstrates how to:
1. Build an interpretable **Actuarial Frequency–Severity GLM** (Poisson GLM with `offset(log(earned_exposure))` $\times$ Gamma GLM for positive claims).
2. Benchmark it against a non-linear **`tidymodels` + `xgboost`** gradient-boosted tree model and a simplified **Legacy Tariff Baseline**.
3. Validate out-of-sample risk lift using **Exposure-Weighted Normalized Gini**, **Decile Lift / Gains**, **Poisson Deviance**, and **Actual-to-Expected (A/E)** calibration.
4. Enforce model governance via **Population Stability Index (PSI)** drift monitoring and geographic subgroup calibration audits.
5. Deliver insights to underwriters and product stakeholders via an interactive **R Shiny Quote Risk Simulator** and an **Executive RMarkdown Report**.

---

## Repository Structure

```text
usaa-auto-claims-risk-modeling/
├── R/
│   ├── utils_metrics.R             # Weighted Gini, Decile Lift, Poisson Deviance, PSI
│   ├── 01_generate_data.R          # Reproducible 25,000-policy synthetic auto portfolio
│   ├── 02_eda_diagnostics.R        # Portfolio KPIs & ggplot2 risk diagnostics
│   ├── 03_train_models.R           # Poisson/Gamma GLMs + tidymodels XGBoost pipeline
│   └── 04_evaluate_and_validate.R  # Out-of-sample lift, calibration, and PSI drift checks
├── app/
│   └── app.R                       # Interactive Shiny Pure Premium & Telematics Simulator
├── reports/
│   └── executive_summary.Rmd       # Stakeholder-ready HTML executive summary
├── tests/
│   └── testthat/
│       └── test_pipeline.R         # Unit tests for data integrity, Gini, and PSI
├── .github/workflows/r-ci.yml      # GitHub Actions CI for automated testing & pipeline runs
├── DESCRIPTION                     # Package-style dependency manifest
├── install_packages.R              # One-command CRAN dependency installer
├── run_all.R                       # Master reproducible pipeline script
└── RESUME_HIGHLIGHTS.md            # Quantified resume bullets & interview talking points
```

---

## Quick Start

### 1. Install Dependencies
```bash
Rscript install_packages.R
```

### 2. Run the End-to-End Modeling Pipeline
```bash
Rscript run_all.R
```
This generates the synthetic 25,000-policy dataset, exports EDA & decile lift charts to `outputs/figures/`, saves validation tables to `outputs/tables/`, and serializes trained models to `outputs/models/claims_models.rds`.

### 3. Run Unit Tests
```bash
Rscript -e "testthat::test_dir('tests/testthat', stop_on_failure = TRUE)"
```

### 4. Launch the Interactive Shiny Risk Simulator
```bash
Rscript -e "shiny::runApp('app')"
```

### 5. Render the Executive Report
```bash
Rscript -e "rmarkdown::render('reports/executive_summary.Rmd')"
```

---

## Methodology Highlights

| Component | Approach | Why It Matters in P&C Insurance |
| :--- | :--- | :--- |
| **Frequency Model** | Poisson GLM (`log` link) + `offset(log(earned_exposure))` | Properly normalizes partial-year policies and yields auditable rating relativities ($\exp(\beta)$). |
| **Severity Model** | Gamma GLM (`log` link), weighted by `claim_count` | Captures right-skewed claim costs conditional on claim occurrence. |
| **ML Benchmark** | `tidymodels` (`recipes` + `parsnip` + `xgboost`) | Tests whether non-linear interactions improve pure premium lift over GLMs. |
| **Validation** | Exposure-weighted Normalized Gini, Decile Lift, A/E Ratio | Standard actuarial discrimination and calibration metrics on 20% stratified holdout. |
| **Governance (SR 11-7)** | Population Stability Index (PSI) & Territory Calibration | Quantifies distribution drift (`PSI < 0.10`) and monitors subgroup fairness. |

---

## Author

**Radha Vani** — GitHub: [@radhavani19-ui](https://github.com/radhavani19-ui)
