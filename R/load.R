# source("R/load.R") from the repo root loads everything.
if (!file.exists("R/load.R")) stop("Run this from the repo root.")
PROJECT_FILES <- normalizePath(file.path("R", c("simulate.R", "expected.R",
                                                "fit.R", "summarize.R")))
for (f in PROJECT_FILES) source(f)
