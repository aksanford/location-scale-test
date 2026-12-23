# Step 3: 200 replications per level, 1,200 fits. Saves every estimate and seed.
source("R/load.R")

started <- Sys.time()
estimates <- run_design(make_design(200))
write.csv(estimates, "results/03_estimates.csv", row.names = FALSE)

summary_table <- summarize_estimates(estimates)
write.csv(summary_table, "results/03_summary.csv", row.names = FALSE)
writeLines(c(paste("glmmTMB", packageVersion("glmmTMB")),
             capture.output(sessionInfo())), "results/session_info.txt")
print(summary_table, digits = 3)
print(Sys.time() - started)
