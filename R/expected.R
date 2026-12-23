# What the item-mean fits should land on, worked out before fitting anything.
#
# The item mean's within-person variance for person i is
#   exp(a_i) + psi / n_items,
# so the location-scale model sees log(exp(a_i) + psi / n_items) instead of a_i.
# Its mean and SD over a_i ~ N(0, sd_logvar^2) are the two targets. That log is
# not exactly normal, so these are close approximations, not exact limits.

expected_item_mean <- function(omega, n_items = N_ITEMS, sd_logvar = SD_LOGVAR) {
  noise <- psi_from_reliability(omega, n_items) / n_items
  average <- function(f) {
    integrate(function(a) f(log(exp(a) + noise)) * dnorm(a, 0, sd_logvar),
              -8 * sd_logvar, 8 * sd_logvar, rel.tol = 1e-10)$value
  }
  m <- average(identity)
  s <- sqrt(average(function(x) (x - m)^2))
  c(typical_variance = exp(m), spread_logvar = s)
}

# Long table of targets: the truth for eta, the predictions for the item mean.
expected_table <- function(reliability = RELIABILITY) {
  do.call(rbind, lapply(reliability, function(omega) {
    data.frame(
      reliability = omega,
      outcome = rep(c("eta", "item_mean"), each = 2),
      quantity = rep(c("typical_variance", "spread_logvar"), 2),
      truth = rep(c(1, SD_LOGVAR), 2),
      expected = c(1, SD_LOGVAR, expected_item_mean(omega))
    )
  }))
}
