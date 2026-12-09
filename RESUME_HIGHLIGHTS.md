# Resume Highlights & Interview Talking Points (USAA Data Scientist III)

Copy-paste ready bullet points with your **exact verified holdout metrics** from `run_all.R`.

---

## Resume Project Section

**Personal Auto Insurance Claims Frequency, Severity & Pure Premium Modeling** | *R, tidyverse, tidymodels, XGBoost, Shiny, testthat, GitHub Actions*  
*GitHub:* `https://github.com/radhavani19-ui/auto-claims-risk-modeling`

- Built an end-to-end personal auto insurance pricing pipeline in **R** (`tidyverse`, `tidymodels`, `stats::glm`) over a 25,000-policy (15,593 earned-exposure) portfolio, combining **Poisson Frequency** (with `offset(log(earned_exposure))`) and **Gamma Severity** GLMs to predict annualized pure premium.
- Achieved a **+43.1% relative Normalized Gini lift** over a legacy rating baseline (`0.3632` vs. `0.2538`) on a 20% stratified holdout set, reducing pure premium RMSE to **$1,605** and tightening portfolio **Actual-to-Expected (A/E) calibration to `0.987`** (vs. `1.250` legacy), while benchmarking against a **`tidymodels` + `xgboost`** challenger (`0.3338` Gini).
- Implemented **SR 11-7–aligned model risk governance** in R, including **Population Stability Index (PSI)** drift monitoring (`PSI < 0.10`), 10-decile lift analysis, and geographic territory calibration audits (Suburban A/E `0.990`, Urban `0.953`, Rural `1.074`).
- Engineered an interactive **R Shiny Pure Premium Simulator** and automated **RMarkdown** executive report to communicate telematics and member-tenure pricing sensitivity to non-technical stakeholders.
- Enforced production engineering rigor with modular R scripts, **10/10 passing `testthat` unit tests**, and **GitHub Actions CI** automating full test and pipeline verification on every push.

---

## Top Interview Talking Points for USAA Data Scientist III

1. **Why Frequency–Severity GLM instead of only XGBoost?**  
   In regulated P&C insurance, state rate filings require explainable, monotonic rating relativities ($\exp(\beta)$). Modeling frequency (Poisson) and severity (Gamma) separately also reflects different underlying drivers (e.g., telematics drives frequency strongly; vehicle value drives severity strongly), while XGBoost serves as a challenger benchmark to spot missed interactions.
2. **Why use `offset(log(earned_exposure))`?**  
   Not all policies are in force for a full 12 months. Including `offset(log(earned_exposure))` in a log-link Poisson GLM ensures expected claims scale linearly with exposure time rather than biasing frequency estimates.
3. **How do you monitor model risk in production (SR 11-7)?**  
   Track **PSI** on predicted pure premium distributions (`< 0.10` stable, `0.10–0.25` moderate shift, `>= 0.25` significant drift) alongside segment-level **Actual-to-Expected (A/E)** ratios to catch calibration decay early.
