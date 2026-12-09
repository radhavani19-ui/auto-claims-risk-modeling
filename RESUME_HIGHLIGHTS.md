# Resume Highlights & Interview Talking Points (USAA Data Scientist III)

Use these tailored bullet points on your resume once you run `run_all.R` and plug in your exact observed Gini / lift numbers from `outputs/tables/model_validation_summary.csv`.

---

## Resume Project Section

**Personal Auto Insurance Claims Frequency, Severity & Pure Premium Modeling** | *R, tidyverse, tidymodels, XGBoost, Shiny, testthat, GitHub Actions*  
*GitHub:* `https://github.com/radhavani19-ui/usaa-auto-claims-risk-modeling`

- Built an end-to-end personal auto insurance pricing pipeline in **R** (`tidyverse`, `tidymodels`, `stats::glm`) over a 25,000-policy portfolio, combining **Poisson Frequency** (with log-exposure offset) and **Gamma Severity** GLMs to predict annualized pure premium.
- Benchmarked interpretable actuarial GLMs against a **`tidymodels` + `xgboost`** gradient-boosted model and a legacy rating baseline, achieving substantial risk-separation lift measured via **exposure-weighted Normalized Gini** and **10-decile Actual-to-Expected (A/E) lift analysis**.
- Implemented **SR 11-7–aligned model governance checks**, including **Population Stability Index (PSI)** drift monitoring (`PSI < 0.10`) and geographic territory calibration audits, ensuring transparent, auditable rating relativities for regulatory rate filings.
- Engineered an interactive **R Shiny Pure Premium Simulator** and automated **RMarkdown** executive report to communicate telematics and member-tenure pricing sensitivity to non-technical stakeholders.
- Enforced software engineering rigor with modular R scripts, **`testthat`** unit tests covering metric/data integrity, and **GitHub Actions CI** automating full test and pipeline verification on every push.

---

## Top Interview Talking Points for USAA Data Scientist III

1. **Why Frequency–Severity GLM instead of only XGBoost?**  
   In regulated P&C insurance, state rate filings require explainable, monotonic rating relativities ($\exp(\beta)$). Modeling frequency (Poisson) and severity (Gamma) separately also reflects different underlying drivers (e.g., telematics drives frequency strongly; vehicle value drives severity strongly), while XGBoost serves as a challenger benchmark to spot missed interactions.
2. **Why use `offset(log(earned_exposure))`?**  
   Not all policies are in force for a full 12 months. Including `offset(log(earned_exposure))` in a log-link Poisson GLM ensures expected claims scale linearly with exposure time rather than biasing frequency estimates.
3. **How do you monitor model risk in production (SR 11-7)?**  
   Track **PSI** on predicted pure premium distributions (`< 0.10` stable, `0.10–0.25` moderate shift, `>= 0.25` significant drift) alongside segment-level **Actual-to-Expected (A/E)** ratios to catch calibration decay early.
