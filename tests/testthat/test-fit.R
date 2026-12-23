test_that("estimates are on the log variance scale", {
  # Large sample with a true spread of 1. Forgetting to double the log SD
  # terms would return 0.5; reading variances as SDs would miss 1 as well.
  d <- simulate_dataset(.80, seed = 3, n_persons = 400, sd_logvar = 1)
  fit <- fit_location_scale(d, "eta")
  expect_false(fit$failed)
  expect_equal(fit$spread_logvar, 1, tolerance = 0.12)
  expect_equal(fit$typical_variance, 1, tolerance = 0.12)
  expect_equal(fit$sd_level, 1, tolerance = 0.12)
})

test_that("a broken fit is recorded as failed, not dropped", {
  d <- simulate_dataset(.50, 1, n_persons = 5, n_occasions = 5)
  d$eta <- NA_real_
  fit <- fit_location_scale(d, "eta")
  expect_true(fit$failed)
  expect_true(nzchar(fit$message))
})

test_that("bias, RMSE and MCSE match hand calculations, failures left out", {
  est <- data.frame(reliability = .50, outcome = "eta", failed = c(FALSE, FALSE, TRUE),
                    typical_variance = c(1.1, 1.3, 99), spread_logvar = c(.4, .6, 99))
  s <- summarize_estimates(est)
  s <- s[s$outcome == "eta" & s$quantity == "typical_variance", ]
  expect_equal(s$bias, 0.2)
  expect_equal(s$rmse, sqrt((0.1^2 + 0.3^2) / 2))
  expect_equal(s$mcse_bias, 0.1)
  expect_equal(c(s$n_fits, s$n_failed), c(3, 1))
})
