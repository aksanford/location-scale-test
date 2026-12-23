# Bias, RMSE and Monte Carlo standard errors.

QUANTITIES <- c("typical_variance", "spread_logvar")

# Bias and RMSE are against the TRUTH. `expected` is where the fit should land
# if the reasoning in expected.R is right, and `gap` is how far off that it is.
# Failed fits are counted and left out of the averages.
summarize_estimates <- function(estimates) {
  targets <- expected_table(unique(estimates$reliability))
  rows <- lapply(seq_len(nrow(targets)), function(i) {
    target <- targets[i, ]
    cell <- estimates[estimates$reliability == target$reliability &
                        estimates$outcome == target$outcome, ]
    x <- cell[[target$quantity]][!cell$failed]
    data.frame(
      target,
      n_fits = nrow(cell),
      n_failed = sum(cell$failed),
      mean = mean(x),
      bias = mean(x) - target$truth,
      mcse_bias = sd(x) / sqrt(length(x)),
      rmse = sqrt(mean((x - target$truth)^2)),
      gap = mean(x) - target$expected
    )
  })
  do.call(rbind, rows)
}
