# Extra check, not in the plan: why does the spread for the true factor score
# average slightly under 0.5? If it is a small-sample effect of maximum
# likelihood, it should shrink with more people. Same model, 500 people.
source("R/load.R")

design <- make_design(100, reliability = 0.50, master_seed = 2)
cl <- parallel::makePSOCKcluster(max(1, min(4, parallel::detectCores() - 1)))
parallel::clusterExport(cl, "PROJECT_FILES")
parallel::clusterEvalQ(cl, for (f in PROJECT_FILES) source(f))
rows <- parallel::parLapplyLB(cl, design$seed, function(seed) {
  d <- simulate_dataset(0.50, seed, n_persons = 500)
  cbind(n_persons = 500, seed = seed, fit_location_scale(d, "eta"))
})
parallel::stopCluster(cl)
big <- do.call(rbind, rows)
write.csv(big, "results/06_sample_size_check.csv", row.names = FALSE)
x <- big$spread_logvar[!big$failed]
cat(sprintf("500 people: bias of spread %.4f (MCSE %.4f), %d failed\n",
            mean(x) - SD_LOGVAR, sd(x) / sqrt(length(x)), sum(big$failed)))
