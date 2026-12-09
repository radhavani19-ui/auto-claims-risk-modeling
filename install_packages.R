# Install all CRAN dependencies required to run the pipeline, report, and Shiny app

required_packages <- c(
  "dplyr",
  "tidyr",
  "readr",
  "tibble",
  "ggplot2",
  "scales",
  "broom",
  "rsample",
  "parsnip",
  "recipes",
  "workflows",
  "yardstick",
  "xgboost",
  "shiny",
  "rmarkdown",
  "testthat"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  message("Installing missing packages: ", paste(missing_packages, collapse = ", "))
  install.packages(missing_packages, repos = "https://cloud.r-project.org")
} else {
  message("All required packages are already installed.")
}
