# Plain Rscript has no CRAN mirror set, so choose one if none is configured.
if ("@CRAN@" %in% getOption("repos")) {
  options(repos = c(CRAN = "https://cloud.r-project.org"))
}

# Packages for steps 1 to 4 and the tests:
install.packages(c("glmmTMB", "ggplot2", "testthat"))

# Only for the optional corrected model (step 5). It also needs a C++ compiler:
# on Windows, install Rtools first. https://cran.r-project.org/bin/windows/Rtools/
# install.packages("brms")
