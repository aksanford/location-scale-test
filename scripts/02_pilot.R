# Step 2: 20 datasets per level. Stop if eta misses 1 and 0.5, or if the item
# means miss the values worked out in R/expected.R.
source("R/load.R")

estimates <- run_design(make_design(20, master_seed = 1))
write.csv(estimates, "results/02_pilot_estimates.csv", row.names = FALSE)

pilot <- summarize_estimates(estimates)
# The rule: the average lands within 3 Monte Carlo standard errors of target.
pilot$ok <- abs(pilot$gap) < 3 * pilot$mcse_bias
write.csv(pilot, "results/02_pilot_summary.csv", row.names = FALSE)
print(pilot, digits = 3)
if (!all(pilot$ok)) stop("Pilot misses its targets. Debug before the full run.")
