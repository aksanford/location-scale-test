# Optional step: remove the known item noise with brms, on 10 datasets at .50.
#
# sem is the SD of the noise left in an item mean, sqrt(psi / 4). It is treated
# as known. Real data would need it estimated from a measurement model.
source("R/load.R")
library(brms)

omega <- 0.50
datasets <- make_design(200)
datasets <- head(datasets[datasets$reliability == omega, ], 10)  # as in step 3

prepare <- function(seed) {
  d <- simulate_dataset(omega, seed)
  data.frame(id = d$id, m = d$item_mean,
             sem = sqrt(psi_from_reliability(omega) / N_ITEMS))
}
model <- bf(m | se(sem, sigma = TRUE) ~ 1 + (1 | p | id),
            sigma ~ 1 + (1 | p | id))

# Compile once, then reuse the compiled model for every dataset.
compiled <- brm(model, data = prepare(datasets$seed[1]), chains = 0)

rows <- lapply(seq_len(nrow(datasets)), function(k) {
  seed <- datasets$seed[k]
  fit <- update(compiled, newdata = prepare(seed), recompile = FALSE,
                chains = 4, iter = 2000, cores = min(4, parallel::detectCores()),
                seed = k, refresh = 0)
  draws <- as_draws_df(fit)
  # brms also works on log SD, so double (and exponentiate) the draws.
  spread <- 2 * draws$sd_id__sigma_Intercept
  typical <- exp(2 * draws$b_sigma_Intercept)
  data.frame(rep = datasets$rep[k], seed = seed,
             spread = mean(spread),
             spread_low = quantile(spread, .025), spread_high = quantile(spread, .975),
             typical = mean(typical),
             typical_low = quantile(typical, .025), typical_high = quantile(typical, .975),
             max_rhat = max(rhat(fit), na.rm = TRUE),
             min_ess_ratio = min(neff_ratio(fit), na.rm = TRUE),
             divergent = sum(subset(nuts_params(fit), Parameter == "divergent__")$Value),
             row.names = NULL)
})
corrected <- do.call(rbind, rows)

# Put the uncorrected fits to the same datasets alongside, from step 3.
step3 <- read.csv("results/03_estimates.csv")
for (outcome in c("item_mean", "eta")) {
  match_rows <- step3[step3$outcome == outcome, ]
  corrected[[paste0("spread_", outcome)]] <-
    match_rows$spread_logvar[match(corrected$seed, match_rows$seed)]
}
write.csv(corrected, "results/05_corrected.csv", row.names = FALSE)
print(corrected, digits = 3)
