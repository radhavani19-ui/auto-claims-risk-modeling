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
  user_lib <- Sys.getenv("R_LIBS_USER")
  if (nzchar(user_lib)) {
    dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
    .libPaths(c(user_lib, .libPaths()))
  }
  repos <- getOption("repos")
  if (is.null(repos) || identical(unname(repos["CRAN"]), "@CRAN@")) {
    repos <- c(CRAN = "https://cloud.r-project.org")
  }
  message("Installing missing packages: ", paste(missing_packages, collapse = ", "))
  install.packages(
    missing_packages,
    lib = .libPaths()[1],
    repos = repos
  )
  still_missing <- required_packages[
    !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
  ]
  if (length(still_missing) > 0) {
    stop("Failed to install packages: ", paste(still_missing, collapse = ", "))
  }
} else {
  message("All required packages are already installed.")
}
