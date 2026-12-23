# Run from the repo root: Rscript tests/testthat.R
source("R/load.R")
testthat::test_dir("tests/testthat", env = globalenv(), stop_on_failure = TRUE)
